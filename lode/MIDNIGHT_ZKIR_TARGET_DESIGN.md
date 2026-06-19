# CABOL Midnight ZKIR Target Design

> Last updated: 2026-06-20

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

Review lock, 2026-06-20: the current design intentionally chooses one
positive spelling per privacy-critical concept. `PERSISTENT-HASH` is a
COBOL-85 intrinsic `FUNCTION`, not a `CALL`; a hash preimage is byte
storage (`PIC X(N) USAGE IS OCTET-VECTOR` or `OCTET-VECTOR LENGTH N`),
not a field scalar by default; ledger disclosure preserves
source-before-target order (`MOVE source TO target WITH DISCLOSURE`, or
alias `DISCLOSE source TO target`); and overwide target-boundary values
are local ZK circuit generation errors, classified more specifically as
`input-adapter` or `proof-setup`, never silent truncations. These choices
are semantic boundaries for the compiler, not house-style preferences.

Author-facing shorthand:

- pure deterministic circuit computation is `FUNCTION`;
- host or witness interaction is explicit `CALL ... RETURNING`;
- byte transport data is `OCTET-VECTOR` / `PIC X(N) USAGE IS
  OCTET-VECTOR`;
- backend scalar arithmetic is `ZK-FIELD-ELEMENT` /
  `PIC 9(78) USAGE IS COMPUTATIONAL-X`;
- ledger publication is `MOVE source TO target WITH DISCLOSURE`, with
  `DISCLOSE source TO target` as the only disclosure alias;
- overwide entry-point and witness values fail before circuit execution
  as local ZK circuit generation errors.

Read every example below using three categories:

- **canonical source** is the spelling generated examples should use;
- **accepted alias** is valid source that lowers to the same checked AST
  node as the canonical spelling;
- **invalid-profile fixture** is source used only to test diagnostics.
  The compiler may suggest a fix-it for it, but must not silently accept
  or normalize it as legacy compatibility.

That distinction matters at the ZK boundary. `FUNCTION
PERSISTENT-HASH(...)` and `CALL "PERSISTENT-HASH"` are not two spellings
for one operation; byte-vector declarations and field-scalar declarations
are not interchangeable storage optimizations; and a 100-byte caller
value for `PIC X(64)` is not a 64-byte value plus warning metadata.

The type decision is PIC-first, not backend-first. The front end keeps a
canonical triple for every storage declaration: `(PIC shape, USAGE
interpretation, semantic domain)`. Syntax sugar is allowed only when it
fills in that triple without changing the domain:

| Source spelling | Canonical PIC / USAGE | Domain | v1 note |
| --- | --- | --- | --- |
| `PIC X(N)` | `PIC X(N)` | ordinary fixed byte/text field | Legal, but not enough to mark a cryptographic byte vector. |
| `PIC X(N) USAGE IS OCTET-VECTOR` | `PIC X(N) USAGE IS OCTET-VECTOR` | exact byte vector | Use for hash preimages, digests, public keys, and Compact `Bytes<N>`. |
| `OCTET-VECTOR LENGTH N` | `PIC X(N) USAGE IS OCTET-VECTOR` | exact byte vector | Convenience sugar only; never `PIC 9(78)`. |
| `PIC 9(78) USAGE IS COMPUTATIONAL-X` | `PIC 9(78) USAGE IS COMPUTATIONAL-X` | scalar field element | Use for backend field arithmetic values. |
| `ZK-FIELD-ELEMENT` | `PIC 9(78) USAGE IS COMPUTATIONAL-X` | scalar field element | Convenience sugar for the scalar row. |
| `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT` | `PIC 9(78) USAGE IS COMPUTATIONAL-X` | scalar field element | Accepted usage alias on the exact field-sized numeric PIC. |

The bulletin-board `SECRET-KEY` is a byte-vector hash preimage, so its
positive v1 declaration is the byte-vector row, not the scalar row. A
future source program may convert bytes to a field element only through
an explicit conversion intrinsic with visible range checks; declaration
sugar must not perform that conversion implicitly. The mixed spelling
`OCTET-VECTOR LENGTH N USAGE IS ZK-FIELD-ELEMENT` remains a diagnostic
because it asks for byte transport and scalar arithmetic in the same
declaration.

For the exact review questions that prompted this pass, v1 answers are:

| Question | CABOL v1 answer |
| --- | --- |
| Hash as `CALL` or intrinsic? | Use COBOL-85 intrinsic syntax: `MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY) TO DERIVED-KEY.` The string-named `CALL "PERSISTENT-HASH" ... RETURNING ...` form is a diagnostic fixture only. |
| Secret key as bytes or scalar field? | The bulletin-board secret key is a byte-vector hash preimage: `OCTET-VECTOR LENGTH 32`, desugaring to `PIC X(32) USAGE IS OCTET-VECTOR`. Scalar field storage is separate: `ZK-FIELD-ELEMENT`, desugaring to `PIC 9(78) USAGE IS COMPUTATIONAL-X`. |
| Does `OCTET-VECTOR LENGTH 32` mean `PIC 9(78)`? | No. That would silently reinterpret bytes as a scalar. Any bytes-to-field operation must be an explicit future intrinsic with visible range-checking behavior. |
| Disclosure verb order? | Canonical source is `MOVE source TO ledger-target WITH DISCLOSURE`; accepted alias is `DISCLOSE source TO ledger-target`. The reversed `DISCLOSE ledger-target FROM source` sketch is rejected. |
| Overwide `PIC X(64)` boundary input? | Raise a local ZK circuit generation diagnostic such as `MIDNIGHT-SIZE-001`, with phase `input-adapter` for public entry arguments or `proof-setup` for witness/ledger snapshots. Do not truncate, do not run contract logic, and do not report it as an on-chain rejection. |
| Current UPLC target name? | `CARDANO-UPLC-V3`, alongside `MIDNIGHT-ZKIR-V1`. `PLUTUS-UPLC-V3` is not an alias because UPLC already means Untyped Plutus Core; `CARDANO` names the host ledger and script-context semantics. |

Example consistency rule: every positive Midnight example in this
document must use the same v1 surface that the compiler is expected to
accept. If an older sketch form appears, it must be fenced as
`cobol-invalid`, described as a diagnostic fixture, or shown in a
rejected-column table. In particular, positive snippets must not mix
`CALL "PERSISTENT-HASH"` with `FUNCTION PERSISTENT-HASH(...)`, must not
spell a bulletin-board byte preimage as scalar-field storage, must not
write `DISCLOSE target FROM source`, and must not model a boundary-size
failure as a successful truncating move.

## Normative Syntax Contract

These decisions are normative for positive examples, compiler
diagnostics, generated properties, golden fixtures, and fix-it
rewrites. If an older exploratory sketch conflicts with this section,
this section wins.

| Concern | CABOL v1 rule |
| --- | --- |
| required target | Every source must declare `COMPILER-TARGET`. The canonical spellings are `CARDANO-UPLC-V3` and `MIDNIGHT-ZKIR-V1`; there is no default target and no `PLUTUS-UPLC-V3` alias. |
| deterministic Midnight hash | Use COBOL-85 intrinsic syntax: `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)`. It is a pure expression valid in `MOVE`, `IF`, `COMPUTE`, and property `EXPECT` clauses. `CALL "PERSISTENT-HASH" ... RETURNING ...` is an invalid-profile fixture, not an accepted alias. |
| call taxonomy | New deterministic source-level operations that behave like expressions use `FUNCTION`. `CALL` remains for host/witness operations, plus the already-shipped deterministic `data-constr-*` accessor family. That Data accessor exception is compatibility surface, not a precedent for spelling `PERSISTENT-HASH` as a `CALL`. |
| witness fetch | Use explicit host-call result syntax: `CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY`. Do not use `CALL "GET-LOCAL-WITNESS" USING SECRET-KEY` as an implicit by-reference output in positive Midnight examples. |
| byte-vector values | A hash preimage, digest, public key, or Compact `Bytes<N>` value is byte transport data: `PIC X(N) USAGE IS OCTET-VECTOR` or `OCTET-VECTOR LENGTH N`. Bare `PIC X(N)` is ordinary fixed-width byte/text storage. `PIC 9(78) USAGE IS COMPUTATIONAL-X` is scalar-field storage and is not the bulletin-board secret-key type unless an explicit bytes-to-field conversion exists in source. |
| type sugar | `OCTET-VECTOR LENGTH N` desugars to `PIC X(N) USAGE IS OCTET-VECTOR`, never to `PIC 9(78)`. `ZK-FIELD-ELEMENT` desugars to `PIC 9(78) USAGE IS COMPUTATIONAL-X`. `USAGE IS ZK-FIELD-ELEMENT` is accepted only as a scalar-field usage alias on explicit `PIC 9(78)`. These forms are not interchangeable, and `OCTET-ECTOR` is a typo with a diagnostic suggestion, not a compatibility spelling. The tempting shortcut `OCTET-VECTOR LENGTH 32 => PIC 9(78)` is explicitly rejected because it changes a byte-vector value into a field scalar. The canonical compiler type is the pair `(PIC shape, USAGE interpretation)`, not a backend-looking scalar bucket. |
| disclosure write | Use `MOVE source TO ledger-target WITH DISCLOSURE` as the house style. `DISCLOSE source TO ledger-target` is an accepted alias for the same checked disclosure move. `DISCLOSE ledger-target FROM source` is rejected; the compiler must not guess or swap operands at a privacy boundary. |
| overwide fixed-width input | A 100-byte value supplied for `PIC X(64)` is a local ZK circuit generation error, normally `MIDNIGHT-SIZE-001`. Public entry arguments use phase `input-adapter`; witness returns and ledger snapshots use phase `proof-setup`. The adapter validates the supplied value as-is; it is not silently truncated, not converted into `REJECT-TRANSACTION`, not catchable by contract code, and not submitted as an on-chain transaction. |

The point of the stricter rule is semantic, not aesthetic: truncating or
coercing a boundary value would make the generated proof attest to a
different statement than the caller supplied.

The canonical bulletin-board fragment is therefore:

```cobol
05 SECRET-KEY OCTET-VECTOR LENGTH 32.
05 DERIVED-KEY OCTET-VECTOR LENGTH 32.

CALL "GET-LOCAL-WITNESS"
    RETURNING SECRET-KEY.

MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
    TO DERIVED-KEY.

MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE.
```

The matching invalid-profile fragment is:

```cobol-invalid
      * Legal scalar storage in general, but invalid for this hash
      * preimage unless source performs an explicit bytes-to-field
      * conversion first.
05 SECRET-KEY PIC 9(78) USAGE IS COMPUTATIONAL-X.

      * Invalid-profile fixture: pure deterministic hash is a FUNCTION,
      * not a host CALL.
CALL "PERSISTENT-HASH" USING DOMAIN-SEPARATOR SECRET-KEY
    RETURNING DERIVED-KEY.

      * Invalid-profile fixture until by-reference witness outputs are
      * specified. Positive examples use RETURNING.
CALL "GET-LOCAL-WITNESS" USING SECRET-KEY.

      * Invalid-profile fixture: CABOL keeps source-before-target order.
DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE.
```

The first declaration above is invalid only as a bulletin-board secret
key, not as a scalar-field declaration in general. The issue is semantic:
hash preimages are byte vectors; backend field elements are scalars.
Property generators, ABI manifests, and direct-ZKIR handoff artifacts
must preserve that distinction instead of choosing the most
backend-looking storage bucket.

Critical review outcome: these are not interchangeable style choices.
`FUNCTION PERSISTENT-HASH(...)` is chosen because COBOL-85 intrinsic
functions are expressions; using `CALL` would incorrectly classify a
pure circuit operation as a host callback. PIC remains the canonical
source type layer, but PIC-first does not mean every ZK-friendly value
collapses to `PIC 9(78)`: `OCTET-VECTOR LENGTH N` is byte storage,
while `ZK-FIELD-ELEMENT` is scalar-field storage. Disclosure keeps
COBOL source-before-target order, and fixed-width boundary failures
are proof-input failures before the contract procedure executes.

Implementation-facing corollaries:

- the parser must produce a distinct intrinsic-function expression for
  `FUNCTION PERSISTENT-HASH(...)`; it must not accept
  `CALL "PERSISTENT-HASH"` and silently rewrite it into that expression;
- the existing deterministic `CALL "data-constr-*"` surface is a
  special case inherited from the current Data accessor API. It should
  be modeled explicitly rather than generalized into "all deterministic
  primitives are CALLs";
- the declaration model should retain both post-desugaring facts:
  `PIC` shape and `USAGE` interpretation. Source sugar may fill those
  facts in, but it must not collapse byte vectors and field scalars into
  one backend-looking bucket;
- `OCTET-VECTOR LENGTH N` is byte storage sugar only. If a future CABOL
  program wants to interpret bytes as a field element, that conversion
  must be a named intrinsic with range-checking behavior visible in
  source; it must not be hidden inside a declaration spelling;
- `MOVE source TO target WITH DISCLOSURE` and
  `DISCLOSE source TO target` normalize to the same checked disclosure
  move. `DISCLOSE target FROM source` is not a compatibility spelling;
- external entry-point arguments and witness callback returns are
  validated by the local Midnight adapter before procedure execution.
  A width failure there is not represented as a truncating COBOL move,
  a caught `REJECT-TRANSACTION`, or an on-chain verifier rejection.

Phase-by-phase implementation contract:

| Phase | Required behavior |
| --- | --- |
| parser | Accept `FUNCTION PERSISTENT-HASH(...)` as an intrinsic expression and reject `CALL "PERSISTENT-HASH"` under `MIDNIGHT-ZKIR-V1` with a fix-it diagnostic. |
| witness-call validation | Accept explicit `RETURNING` witness results and reject implicit-output `USING` witness fetches until CABOL specifies by-reference host-call ABI semantics. |
| declaration desugaring | Expand `OCTET-VECTOR LENGTH N` to `PIC X(N) USAGE IS OCTET-VECTOR`; expand `ZK-FIELD-ELEMENT` to `PIC 9(78) USAGE IS COMPUTATIONAL-X`; never use one expansion to repair the other. |
| privacy lowering | Normalize `MOVE source TO target WITH DISCLOSURE` and `DISCLOSE source TO target` to the same checked disclosure move; reject `DISCLOSE target FROM source` without swapping operands. |
| ABI / adapter | Validate supplied linkage arguments, witness returns, and ledger snapshots against the original value and the canonical PIC/USAGE metadata before proof construction. |
| diagnostics | Report overwide target-boundary values as local ZK circuit generation errors such as `MIDNIGHT-SIZE-001`, with phase `input-adapter` or `proof-setup`; do not report them as contract `REJECT-TRANSACTION` branches or on-chain rejections. |

The compiler-facing normalization is deliberately small:

```text
FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
  -> IntrinsicExpression(name = PERSISTENT-HASH, arguments = [...])

CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY
  -> HostWitnessCall(name = GET-LOCAL-WITNESS, returning = SECRET-KEY)

MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE
DISCLOSE PASSING-MESSAGE TO CURRENT-MESSAGE
  -> DisclosureMove(source = PASSING-MESSAGE, target = CURRENT-MESSAGE)

05 SECRET-KEY OCTET-VECTOR LENGTH 32
  -> PicShape = X(32), Usage = OCTET-VECTOR, Domain = bytes

05 SECRET-SCALAR ZK-FIELD-ELEMENT
  -> PicShape = 9(78), Usage = COMPUTATIONAL-X, Domain = field-scalar
```

There is no normalization rule for `CALL "PERSISTENT-HASH"`, no
operand-swapping rule for `DISCLOSE target FROM source`, and no
byte-vector-to-field coercion rule for `OCTET-VECTOR LENGTH N`.

The reporting contract is equally strict. Local CABOL tooling may print
verbose, COBOL-style reports, but every diagnostic must retain the
machine-readable phase:

| Phase | Contract meaning | Example |
| --- | --- | --- |
| `compile` | source is invalid before artifact generation | `CALL "PERSISTENT-HASH"` under `MIDNIGHT-ZKIR-V1` |
| `input-adapter` | public scenario input does not match ABI metadata | caller supplies 100 bytes for `PIC X(64)` |
| `proof-setup` | witness or ledger snapshot does not match ABI metadata | witness returns 33 bytes for `OCTET-VECTOR LENGTH 32` |
| `contract-reject` | CABOL procedure reached `REJECT-TRANSACTION CODE ...` | authorization hash mismatch |
| `verifier-reject` | generated public proof/input fails verifier checks | malformed submitted proof artifact |

The first three phases are local ZK circuit-input or proof-setup
failures. They stop proof construction and cannot be caught with
`REJECT-TRANSACTION`. A diagnostic report should include the stable
code, source span, declaration name, canonical `PIC` shape, canonical
`USAGE`, semantic domain, expected width or range, supplied width or
kind, and whether the payload is redacted. It should not print private
witness data unless a future local-only debug mode explicitly opts in.

Review lock-in for implementers:

- The `PERSISTENT-HASH` decision is a grammar decision: it is a
  COBOL-85-style intrinsic `FUNCTION`, so properties and executable
  statements share the same expression node. A parser fix-it may point
  from `CALL "PERSISTENT-HASH"` to `FUNCTION PERSISTENT-HASH(...)`, but
  accepting the `CALL` form would make a deterministic circuit operation
  look like a host callback.
- The PIC-first decision does not make every ZK-friendly type a
  `PIC 9(78)` field scalar. `OCTET-VECTOR LENGTH 32` means exactly
  32 bytes; `ZK-FIELD-ELEMENT` means a range-checked backend scalar.
  Crossing those domains requires an explicit future conversion
  intrinsic, not declaration sugar.
- The disclosure decision preserves COBOL source-before-target order.
  `MOVE source TO target WITH DISCLOSURE` is canonical, and
  `DISCLOSE source TO target` is only an alias for that same checked
  move. The reversed draft form is invalid even if the intended operands
  look obvious from names.
- The truncation decision is part of the proof statement. A 100-byte
  scenario value for `PIC X(64)` is the value the user supplied, so the
  local adapter must reject that value before proof construction instead
  of proving a statement about its first 64 bytes.

## Design Decisions From Review

The current direction intentionally resolves several early sketch
inconsistencies:

- `COMPILER-TARGET` is required. There is no default target.
- The canonical target names are `CARDANO-UPLC-V3` and
  `MIDNIGHT-ZKIR-V1`.
- `CARDANO-UPLC-V3` is the current UPLC backend name. Do not use
  `PLUTUS-UPLC-V3`: UPLC already names Untyped Plutus Core, while
  `CARDANO` names the host ledger and V3 script-context semantics.
- Deterministic circuit operations such as `PERSISTENT-HASH` are
  COBOL-85 style intrinsic `FUNCTION`s, not string-named `CALL`s. This
  is a grammar decision, not just a style preference: a deterministic
  circuit computation is an expression and may appear anywhere an
  expression is valid, including `MOVE`, `COMPUTE`, `IF`, and property
  `EXPECT` clauses.
- PIC/USAGE remains the canonical type layer. Convenience forms such as
  `OCTET-VECTOR LENGTH 32` and `ZK-FIELD-ELEMENT` are syntax sugar that
  expands before type checking.
- Read storage declarations as two separate facts: the `PIC` shape
  defines the source-level representation, and `USAGE` defines the
  backend interpretation. Sugar may fill in one or both facts, but it
  must not erase that distinction.
- The deliberately verbose PIC form remains first-class. Sugar is for
  readability and generated examples, not a replacement for the
  canonical storage model used by validation, lowering, properties, and
  diagnostics.
- Bare `PIC X(N)` remains ordinary fixed-width byte/text storage. Use
  `PIC X(N) USAGE IS OCTET-VECTOR` or `OCTET-VECTOR LENGTH N` when the
  value is a cryptographic byte vector, hash preimage, digest, public
  key, or Compact byte-vector ABI value that the compiler, generator,
  and shrinker must distinguish from generic text.
- The sugar is type-preserving. It is a source shorthand for the
  canonical CABOL storage class, not permission to reinterpret bytes as
  scalars or scalars as bytes.
- If a program needs to interpret bytes as a field element, that must be
  an explicit conversion intrinsic with visible range-checking behavior,
  not a declaration-time side effect of `OCTET-VECTOR` sugar.
- `OCTET-VECTOR LENGTH 32` is a fixed byte vector. It must not desugar
  to `PIC 9(78)` or otherwise become a field element by accident.
  Misspellings such as `OCTET-ECTOR` should be parser errors with a
  fuzzy suggestion, not additional compatibility spellings.
- `ZK-FIELD-ELEMENT` is scalar-field sugar for
  `PIC 9(78) USAGE IS COMPUTATIONAL-X`. As a `USAGE` spelling after an
  explicit numeric `PIC`, it is an alias for `COMPUTATIONAL-X`; it is
  not a byte-vector length declaration and it must not be combined with
  `OCTET-VECTOR LENGTH N` in v1.
- The canonical disclosure spelling is `MOVE source TO target WITH
  DISCLOSURE`; `DISCLOSE source TO target` is an accepted alias.
- The old sketch spelling `DISCLOSE target FROM source` is rejected.
  CABOL should keep the ordinary COBOL source-before-target movement
  order everywhere.
- Classic COBOL silent truncation is not used at the ZK boundary.
  Oversized literals, entry-point arguments, and witness values fail
  with diagnostics before proof construction. For a Midnight entry
  point, this is a local ZK circuit generation error in the
  `input-adapter` phase, not an on-chain rejection and not a
  contract-level `REJECT-TRANSACTION`.

### Canonical v1 Spellings

Positive examples, generated contracts, property expectations, and
fix-it diagnostics should converge on the same spellings:

- Pure deterministic circuit computations use COBOL-85 style intrinsic
  functions. For the bulletin-board hash, the valid source form is
  `FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)`. The old
  `CALL "PERSISTENT-HASH" ... RETURNING ...` sketch belongs only in
  negative tests.
- Byte preimages, digests, public keys, and message bytes use byte
  storage: `PIC X(N) USAGE IS OCTET-VECTOR` or the exact sugar
  `OCTET-VECTOR LENGTH N`.
- Backend field scalars use scalar storage:
  `PIC 9(78) USAGE IS COMPUTATIONAL-X`, `ZK-FIELD-ELEMENT`, or
  `PIC 9(78) USAGE IS ZK-FIELD-ELEMENT`.
- `OCTET-VECTOR LENGTH N` and `ZK-FIELD-ELEMENT` are not two spellings
  for the same domain. The former desugars to byte storage; the latter
  desugars to scalar-field storage. A conversion between those domains
  must be an explicit intrinsic if CABOL adds one later.
- Ledger disclosure writes use source-before-target ordering:
  `MOVE source TO target WITH DISCLOSURE` as the house style, or
  `DISCLOSE source TO target` as the accepted alias. The reversed
  `DISCLOSE target FROM source` form is invalid.
- Property setup clauses may still use their own
  `INITIAL ... FROM expression` syntax. That `FROM` belongs to the
  property-testing DSL and accepts ordinary CABOL expressions such as
  `FUNCTION PERSISTENT-HASH(...)`; it is not a disclosure statement and
  does not make `DISCLOSE target FROM source` a valid executable form.
- Fixed-width failures are checked failures. A 100-byte argument for
  `PIC X(64)` fails locally during ZK circuit generation, in the
  `input-adapter` phase, with a size diagnostic such as
  `MIDNIGHT-SIZE-001`; the compiler and harness must not first truncate
  it to 64 bytes and must not report it as an on-chain rejection.

These rules are intentionally stricter than classic COBOL where a
silent move truncation might be expected. At a ZK boundary, truncation
changes the statement being proven, so the failure phase is part of the
source semantics.

Failure-phase vocabulary is therefore normative:

- parser, validation, and static size failures are compile diagnostics;
- malformed scenario inputs and bad witness shapes are local ZK circuit
  generation errors;
- `REJECT-TRANSACTION` is contract logic reached during circuit
  execution;
- on-chain verifier rejection is reserved for public proof or public
  input verification failure after artifact generation.

This is also the rule for compiler diagnostics and examples: do not use
"rejection" as a catch-all for every failure. A 100-byte value supplied
to a `PIC X(64)` entry-point argument is not a failed branch in
`PROCEDURE DIVISION`; it is an invalid circuit input and must be reported
before proof construction. Conversely, `REJECT-TRANSACTION CODE
"BB-AUTH-001"` is contract behavior and may be asserted by properties as
`EXPECT REJECTS CODE "BB-AUTH-001"`.
Witness-tainted conditions may guard a literal `REJECT-TRANSACTION`;
that is the intended assertion shape for checks such as "the local
secret key hashes to the recorded author key." The rejection code and
reason remain public diagnostics and must not be built from private
data.

Normative bulletin-board style:

```cobol
05 SECRET-KEY OCTET-VECTOR LENGTH 32.

MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
    TO DERIVED-KEY.

MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE.
```

Equivalent explicit storage spelling for the secret-key declaration:

```cobol
05 SECRET-KEY PIC X(32) USAGE IS OCTET-VECTOR.
```

Plain `PIC X(32)` is still legal fixed-width storage, but it does not
carry the cryptographic byte-vector intent needed by `PERSISTENT-HASH`
arguments, public-key commitments, or property shrinkers. For those
values, use `USAGE IS OCTET-VECTOR` or the `OCTET-VECTOR LENGTH N`
sugar.

Scalar field storage is a different declaration family. Either of these
forms may be used for a scalar:

```cobol
05 SECRET-SCALAR PIC 9(78) USAGE IS COMPUTATIONAL-X.
```

```cobol
05 SECRET-SCALAR ZK-FIELD-ELEMENT.
```

Those two scalar spellings are equivalent to each other. They are not
equivalent to the byte-vector secret-key declaration above.

The following draft forms are invalid v1 examples. They belong in
negative tests only; they are not legacy aliases and must not appear in
positive examples:

```cobol-invalid
CALL "PERSISTENT-HASH" USING DOMAIN-SEPARATOR SECRET-KEY
    RETURNING DERIVED-KEY.

DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE.

05 SECRET-KEY OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT.
```

The type rule is the critical one: CABOL keeps PIC/USAGE canonical and
allows precise sugar, but byte-vector sugar and field-scalar sugar
expand to different canonical storage classes. `OCTET-VECTOR LENGTH N`
means `PIC X(N) USAGE IS OCTET-VECTOR`; it never means
`PIC 9(78) USAGE IS COMPUTATIONAL-X`.

## Review Resolutions

The design review resolved the draft inconsistencies as follows:

| Draft question | CABOL v1 decision |
| --- | --- |
| `CALL "PERSISTENT-HASH" ... RETURNING DERIVED-KEY` vs `FUNCTION PERSISTENT-HASH(...)` | Use `FUNCTION PERSISTENT-HASH(...)` everywhere. It is a deterministic intrinsic in the COBOL-85 sense. `CALL` remains for witness callbacks and host/context operations. |
| `PIC X(32)` vs `PIC 9(78) USAGE IS COMPUTATIONAL-X` for a secret key | Pick the type from the value semantics. The bulletin-board secret key is a hash preimage, so it is a cryptographic byte vector: `PIC X(32) USAGE IS OCTET-VECTOR` or `OCTET-VECTOR LENGTH 32`. Bare `PIC X(32)` is ordinary fixed-width byte/text storage; it is not scalar storage. Use `PIC 9(78) USAGE IS COMPUTATIONAL-X` only for scalar-field arithmetic values. This is not cosmetic: it changes accepted inputs, generated values, shrinking, and exact-size checks. |
| `OCTET-VECTOR LENGTH 32` as shorthand for `PIC 9(78)` | Reject this shorthand. `OCTET-VECTOR LENGTH 32` expands to `PIC X(32) USAGE IS OCTET-VECTOR`. Only `ZK-FIELD-ELEMENT` expands to `PIC 9(78) USAGE IS COMPUTATIONAL-X`. |
| `OCTET-ECTOR LENGTH 32` | Treat as a spelling error. The parser may suggest `OCTET-VECTOR`, but must not silently accept another sugar name. |
| `USAGE IS ZK-FIELD-ELEMENT` | Allow it only as scalar-field sugar equivalent to `USAGE IS COMPUTATIONAL-X` on a numeric field. Standalone `ZK-FIELD-ELEMENT` expands to `PIC 9(78) USAGE IS COMPUTATIONAL-X`. |
| `OCTET-VECTOR LENGTH 32 USAGE IS ZK-FIELD-ELEMENT` | Reserve/reject in v1. It attempts to declare both byte transport and scalar arithmetic without an explicit conversion. |
| `DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE` | Reject. Use `MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE` or alias `DISCLOSE PASSING-MESSAGE TO CURRENT-MESSAGE`. |
| 100-byte input passed to `PIC X(64)` | Local ZK circuit generation error in the `input-adapter` phase, normally `MIDNIGHT-SIZE-001`. No silent truncation, no proof, no submitted transaction, no contract-level `REJECT-TRANSACTION`, and no on-chain rejection. |

Canonical rewrite of the original bulletin-board sketch:

| Sketch form | Canonical v1 form | Reason |
| --- | --- | --- |
| `CALL "PERSISTENT-HASH" USING DOMAIN-SEPARATOR SECRET-KEY RETURNING DERIVED-KEY` | `MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY) TO DERIVED-KEY` | COBOL-85 intrinsic functions give pure circuit computations expression syntax; `CALL` is reserved for host/context operations and witness callbacks. |
| `05 SECRET-KEY PIC X(32)` | `05 SECRET-KEY PIC X(32) USAGE IS OCTET-VECTOR` or `05 SECRET-KEY OCTET-VECTOR LENGTH 32` | A hash preimage is byte-vector data with exact-width generation and shrinking rules, not generic display text and not a field scalar. |
| `05 SECRET-KEY PIC 9(78) USAGE IS COMPUTATIONAL-X` | Use only for scalar-field values, or spell it as `05 SECRET-SCALAR ZK-FIELD-ELEMENT` | `COMPUTATIONAL-X`/`ZK-FIELD-ELEMENT` means backend scalar arithmetic. It is not the right storage class for the bulletin-board secret key unless the program explicitly converts bytes to a field element. |
| `DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE` | `MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE` | CABOL keeps source-before-target movement order. The `DISCLOSE source TO target` alias is valid, but the reversed `FROM` form is not. |
| Runtime 100-byte value for `PASSING-MESSAGE PIC X(64)` | `MIDNIGHT-SIZE-001` during local circuit-input/proof setup | The supplied value is invalid before the circuit executes. Truncating it would prove a different statement. |

The practical rule for authors and generators is simple: positive
Midnight examples get one canonical spelling per concept. Use
`FUNCTION PERSISTENT-HASH(...)` for pure hash computation, `MOVE source
TO target WITH DISCLOSURE` for public ledger writes, and byte-vector
storage for byte preimages and public commitments. Keep the accepted
`DISCLOSE source TO target` alias for compatibility tests and examples
where the disclosure operation itself is the subject, but do not mix it
into ordinary examples as a second house style.

These rows are normative for examples in this document: if an old form
appears later, it must be in a rejected-example block or an invalid-test
case. Positive Midnight examples should use `FUNCTION
PERSISTENT-HASH(...)`, byte-vector declarations for hash preimages, and
`MOVE ... WITH DISCLOSURE` for ledger writes.

Critical review note: keeping PIC/USAGE canonical does not mean every
ZK-friendly spelling collapses to the same `PIC 9(78)` field
representation. `OCTET-VECTOR LENGTH N` is byte storage and expands to
`PIC X(N) USAGE IS OCTET-VECTOR`. `ZK-FIELD-ELEMENT` is scalar storage
and expands to `PIC 9(78) USAGE IS COMPUTATIONAL-X`. A compiler, oracle,
or shrinker that treats those as interchangeable would be accepting a
different program than the author wrote.

### Compiler Acceptance Checklist

The early bulletin-board sketch intentionally mixed several possible
spellings. The v1 compiler should treat those as resolved language
decisions, not as aliases to be normalized opportunistically.
This checklist is normative for parser work, compiler diagnostics,
examples, property generators, shrinkers, and replay fixtures: a source
form listed as rejected below may appear only in an invalid-profile test
whose expected result is the corresponding diagnostic.

Accepted positive source:

- `MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY) TO
  DERIVED-KEY.`
- `EXPECT ... EQUAL TO FUNCTION PERSISTENT-HASH(...)`.
- `CALL "GET-LOCAL-WITNESS" RETURNING SECRET-KEY.`
- `05 SECRET-KEY OCTET-VECTOR LENGTH 32.`
- `05 SECRET-KEY PIC X(32) USAGE IS OCTET-VECTOR.`
- `05 SECRET-SCALAR PIC 9(78) USAGE IS COMPUTATIONAL-X.`
- `05 SECRET-SCALAR ZK-FIELD-ELEMENT.`
- `MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE.`
- `DISCLOSE PASSING-MESSAGE TO CURRENT-MESSAGE.`

Rejected positive source:

- `CALL "PERSISTENT-HASH" USING ... RETURNING ...`.
- `CALL PERSISTENT-HASH USING ... RETURNING ...`.
- `CALL "GET-LOCAL-WITNESS" USING SECRET-KEY` as an implicit output
  parameter. CABOL may add an explicit by-reference host-call ABI later,
  but v1 witness fetch examples should use `RETURNING` so the data flow
  is visible to the privacy taint checker.
- `OCTET-VECTOR LENGTH N` desugared to `PIC 9(78)`.
- `OCTET-ECTOR LENGTH N`.
- `OCTET-VECTOR LENGTH N USAGE IS ZK-FIELD-ELEMENT`.
- `DISCLOSE CURRENT-MESSAGE FROM PASSING-MESSAGE`.
- any overwide boundary value silently truncated into a fixed-width
  entry-point, witness, or disclosed ledger field.

This checklist deliberately separates byte-vector secrets from field
scalars. A 32-byte secret key used as a hash preimage is byte transport
data and should be declared as `OCTET-VECTOR LENGTH 32` or
`PIC X(32) USAGE IS OCTET-VECTOR`. A backend scalar used for arithmetic
is field data and should be declared as `ZK-FIELD-ELEMENT` or
`PIC 9(78) USAGE IS COMPUTATIONAL-X`. If a program needs to cross that
boundary, it needs an explicit conversion intrinsic with visible range
and failure behavior.

For fixed-width inputs, the compiler and generated local adapter must
validate the value that was actually supplied. A 100-byte
`PASSING-MESSAGE` passed to a `PIC X(64)` linkage field raises a local
ZK circuit generation diagnostic such as `MIDNIGHT-SIZE-001` in the
`input-adapter` phase; it is not truncated to 64 bytes, not run through
`PROCEDURE DIVISION`, not represented as `REJECT-TRANSACTION`, and not
submitted as a transaction that can fail on chain.

The rejected expansion is therefore written as an invalid rule, not as
an alternate lowering:

```text
INVALID: do not map OCTET-VECTOR LENGTH N to PIC 9(78) USAGE IS COMPUTATIONAL-X.
```

That would reinterpret a fixed-length byte string as a scalar. If a
program needs that conversion later, it must use an explicit conversion
intrinsic whose range checks and failure behavior are visible in source.

Conformance checks from this review:

- `MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY) TO
  DERIVED-KEY` is valid procedure syntax.
- `EXPECT ... EQUAL TO FUNCTION PERSISTENT-HASH(...)` is valid property
  syntax because `FUNCTION PERSISTENT-HASH(...)` is an ordinary
  COBOL-85-style expression, not because properties have a separate hash
  assertion form.
- `CALL "PERSISTENT-HASH" ... RETURNING ...` and bare
  `CALL PERSISTENT-HASH ... RETURNING ...` are invalid under
  `MIDNIGHT-ZKIR-V1`.
- `MOVE source TO ledger-field WITH DISCLOSURE` and `DISCLOSE source TO
  ledger-field` are the only positive disclosure forms in v1.
- `DISCLOSE ledger-field FROM source` is invalid and should appear only
  in negative tests.
- An overwide fixed-width input is a local ZK circuit generation error,
  specifically `input-adapter` for entry arguments and `proof-setup` for
  witness or ledger setup. It must not be represented as a truncating
  move and must not be reported as an on-chain rejection.

Each accepted/rejected pair above needs a regression fixture at the
compiler boundary, not only a property-generator check:

| Fixture | Boundary being tested |
| --- | --- |
| valid `FUNCTION PERSISTENT-HASH(...)` in `MOVE`, `IF`, and `EXPECT` | parser expression grammar and deterministic intrinsic lowering |
| invalid `CALL "PERSISTENT-HASH" ... RETURNING ...` | target diagnostic and fix-it without silent recovery |
| valid `OCTET-VECTOR LENGTH N` and `ZK-FIELD-ELEMENT` declarations | declaration desugaring preserves byte-vector and scalar-field domains |
| invalid `OCTET-VECTOR LENGTH N USAGE IS ZK-FIELD-ELEMENT` and `OCTET-ECTOR LENGTH N` | type/parse diagnostics distinguish semantic conflict from typo recovery |
| valid `MOVE source TO target WITH DISCLOSURE` plus alias `DISCLOSE source TO target` | privacy lowering preserves source-before-target order |
| invalid `DISCLOSE target FROM source` | privacy boundary diagnostics do not guess or swap operands |
| overwide linkage or witness value | local ZK circuit generation reports `MIDNIGHT-SIZE-001` with phase `input-adapter` or `proof-setup` before proof construction and before any on-chain submission |

Implementation consequence: examples, generators, and diagnostics should
not carry both draft spellings forward as if they were alternatives.
The compiler may accept multiple positive surface forms only when they
normalize to the same unambiguous AST node. For v1, that means
`MOVE source TO target WITH DISCLOSURE` and `DISCLOSE source TO target`
normalize to a checked disclosure move. It does not mean
`CALL "PERSISTENT-HASH"` normalizes to `FUNCTION PERSISTENT-HASH(...)`,
and it does not mean `DISCLOSE target FROM source` is a tolerated
legacy spelling. Those older forms are negative-test inputs with
actionable fix-it diagnostics.

The same boundary applies to type sugar. Desugaring is a source
canonicalization step, not a semantic coercion step. `OCTET-VECTOR
LENGTH N` canonicalizes to `PIC X(N) USAGE IS OCTET-VECTOR`;
`ZK-FIELD-ELEMENT` canonicalizes to `PIC 9(78) USAGE IS
COMPUTATIONAL-X`. No compiler pass, generator, or shrinker may repair a
type mismatch by changing a byte vector into a scalar field element
unless the source contains an explicit conversion intrinsic with defined
range-checking behavior.

Conformance diagnostics should also distinguish typo recovery from
language compatibility. `OCTET-ECTOR LENGTH 32` may receive a fuzzy
suggestion for `OCTET-VECTOR LENGTH 32`, but accepting the misspelling
would create a hidden third spelling for byte vectors. Likewise, a
compiler diagnostic may say that `CALL "PERSISTENT-HASH"` should be
rewritten as `FUNCTION PERSISTENT-HASH(...)`, but the compiler should
not silently rewrite it and proceed under `MIDNIGHT-ZKIR-V1`.

Because CABOL is unreleased, these are intentional v1 breaking choices,
not deprecation warnings. The parser, validator, property generator, and
artifact emitters should not preserve `PLUTUS-UPLC-V3`, old
`CALL "PERSISTENT-HASH"` hashing, `DISCLOSE target FROM source`,
byte-vector-to-field declaration coercion, or truncating ZK-boundary
moves as compatibility modes. Those forms are useful as invalid-profile
fixtures only when the expected diagnostic is part of the test.

### Implementation Artifacts To Keep In Sync

The syntax decisions above must be visible in the compiler artifacts,
not just accepted by the parser:

- the AST should distinguish intrinsic `FUNCTION PERSISTENT-HASH(...)`
  expressions from host `CALL` statements. Lowering may then route the
  former to deterministic circuit operations and the latter through
  witness / host-call plumbing;
- declaration metadata should preserve source spelling, canonical `PIC`
  shape, canonical `USAGE`, semantic domain, and exact-width policy.
  For example, `OCTET-VECTOR LENGTH 32` should lower to
  `PIC X(32) USAGE IS OCTET-VECTOR` with an exact 32-byte policy, while
  `ZK-FIELD-ELEMENT` should lower to
  `PIC 9(78) USAGE IS COMPUTATIONAL-X` with scalar-field range checks;
- the ABI manifest should expose those same facts so entry-point
  adapters and witness callback adapters can reject bad values before
  proof construction;
- disclosure lowering should record the normalized source and target of
  the checked disclosure move. Accepted spellings may share one IR node,
  but the rejected `DISCLOSE target FROM source` form must not produce an
  IR node by swapping operands;
- source maps and diagnostics should report the original supplied source
  form. A fix-it may suggest `FUNCTION PERSISTENT-HASH(...)` or `MOVE ...
  WITH DISCLOSURE`, but the compiler should not silently compile the
  repaired program;
- property replay and direct-ZKIR plans should consume the canonical
  artifact metadata rather than inferring byte/scalar domains from names
  such as `SECRET-KEY` or from backend-sized representations.

This is the guardrail against two easy mistakes: treating a pure hash as
an effectful host call, and treating a 32-byte vector as equivalent to a
field scalar because both fit naturally in a ZK backend. CABOL source
must keep those distinctions explicit until an intentional conversion
intrinsic is added.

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

   Failed assertions, bad witness shape, or oversized inputs before a
   transaction is submitted.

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

Only the last case is an on-chain rejection. The first four are local
errors and must not produce a proof or submitted transaction.

The input adapter must validate the original supplied value, not the
value after a COBOL-style move. If a caller supplies 100 bytes for a
`PIC X(64)` argument, the adapter sees 100 bytes and raises a local
error. It must not first truncate to 64 bytes and then present the
truncated value to the circuit.

CABOL exposes this rule through the Midnight input-adapter API. The
adapter validates supplied entry-point arguments and witness callback
returns against the lowered IR / manifest ABI before proof construction.
For fixed byte values, ordinary `PIC X(N)` arguments reject overwide
values and `OCTET-VECTOR LENGTH N` values require exactly `N` bytes.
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
values with a local input diagnostic. `Field` ABI slots, including
`ZK-FIELD-ELEMENT` and raw `USAGE DATA` values after lowering, accept
field/data payloads only; integers, bytes, booleans, unit, and empty
field payloads are local input errors. These are proof setup failures,
not contract decisions and not on-chain verifier rejections.

The adapter also validates complete public ledger snapshots used for
local proof setup. Every supplied ledger item must match a
`LEDGER-STORAGE` declaration, required ledger items must be present, and
`MAP-OF` ledger values are checked entry-by-entry against their declared
key/value domains. For example, `MAP-OF BYTESTRING TO INTEGER` requires
each key to be an exact 32-byte value and each value to be a
non-negative integer. Bad ledger snapshots are local proof-input
diagnostics; they do not run the CABOL procedure and cannot be caught by
`REJECT-TRANSACTION`.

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
- `MAP-OF` ledger declarations as Compact `Map<K,V>` types for the
  initial BYTESTRING / INTEGER / DATA subset, with BYTESTRING fixed at
  `Bytes<32>` until CABOL has length-parameterized map declarations;
- `MAP-NAME(KEY)` source operands as Compact `map.lookup(key)` ledger
  operations, with diagnostics for key arity/type mismatches and
  materialized local `OCCURS` key operands lowered through guarded
  finite selection;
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
  include valid local `SET condition-name TO TRUE` assignments;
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
  or prior local static integer assignments;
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
- ledger `MAP-OF` entry iteration (`PERFORM VARYING key, value IN MAP`)
  with `MIDNIGHT-MAP-004` until CABOL specifies a bounded,
  deterministic map-entry materialization model for Midnight;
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
  contract.compact
  contract.direct-zkir-plan.json
  contract.direct-zkir-boundary.json
  contract.direct-zkir-draft.json
  contract.direct-zkir-wire-program.json
  contract.direct-zkir-encoder-input.json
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
for encoder-ready pure circuits. If the Compact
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
`proofArtifactStatus`, generated artifact lists, and toolchain status
without the full ABI and direct-ZKIR analysis. Tools that only need to
locate `.zkir`, `.bzkir`, `.prover`, and `.verifier` files should prefer
this index over scraping the larger manifest.

The manifest's `proofPlan` object is CABOL-owned and derived from
Midnight IR rather than Compact output. It records every exported
circuit's public argument names, whether a proof is required, observed
witness callbacks, ledger reads, ledger writes, return type,
`proofSurface`, and `proofArtifactPolicy`, plus a
`proofSurfaceSummary` split into provable ZKIR circuits, witness-only
impure runtime circuits, and pure runtime circuits. This is the stable
pre-proof handoff for local proof runners and a later raw-ZKIR emitter:
it answers "what public state and private callbacks does this circuit
need?" without re-parsing Compact or inferring dependencies from
generated JavaScript.

The manifest's `directZkirEligibility` object is also CABOL-owned and
derived from Midnight IR. Version 1 is an analysis-only gate for the
`pure-deterministic-circuit` subset: it records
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
`ledger-state`, `witness-callback`, `disclosure-boundary`,
and `witness-storage`. A circuit with no reasons is a
candidate for the
later raw-ZKIR comparison spike; it is not yet emitted as raw ZKIR by
CABOL. The privacy bulletin board is ineligible because it touches
ledger state, uses a witness callback, and discloses values. Its
rejection points remain proof-boundary metadata but are no longer a
direct-emitter blocker for otherwise pure circuits.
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
that are eligible under the `pure-deterministic-circuit` analysis. It
records top-level pure-candidate and emitter-readiness aggregates:
`eligibleCircuits` / `eligibleCircuitCount` preserve the
ledger/witness/disclosure eligibility result, while
`emitterReadyCircuits`, `emitterReadyCircuitCount`,
`emitterBlockedCircuits`, and `emitterBlockedCircuitCount` distinguish
which pure candidates are ready for the current raw-emitter subset. It
also records public inputs, working constants, a per-circuit `values` table
that classifies public inputs, constants, and working values by role,
storage, Compact type, and constant payload, assignment operations,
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
identifiers. The `emitterSupport` fields classify each normalized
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
left/right expression nodes.
Pure indexed Compact reads such as `receiver[index]` are also
structured as `index-access` nodes with result type, receiver/index
expression IDs, receiver/index operand types, and nested receiver/index
expression nodes. Collection and byte expression nodes preserve the
operand type metadata needed by later raw lowering: map/key types for
`map.lookup`, receiver/needle types for `.length`, `.includes`, and
indexed reads, source type for bounded `slice<N>(expr, offset)` calls,
and component types for `Bytes[...]` concatenation.
Generic Compact-style calls that are not one of CABOL's explicitly
supported intrinsic families are now preserved as `function-call` nodes
with `functionName`, argument expression IDs, argument types, and nested
argument expressions. Known cryptographic calls also preserve result
shape, for example `sha_256(source_value : Bytes<32>)` is typed as
`Bytes<32>` instead of an opaque `Field`. Known typed cryptographic
function calls now use the supported direct handoff path; arbitrary
Compact-style calls still remain raw-emitter blockers with the reason
`unsupported-function-call`. This is targeted promotion of named,
typed functions, not permission to treat arbitrary Compact calls as
supported direct ZKIR.

Ineligible circuits are not raw-emitted, but they are no longer opaque.
Each `skippedCircuits` entry carries a `blockedPlan` with the same value,
expression, operation, and value-flow tables as eligible plans, plus
`eligible: false` and `blockingReasons`. The operation rows preserve the
effect shape that currently blocks direct emission: witness callbacks
are `host-call` operations, ledger map writes are `map-insert`
operations, local diagnostics are `display` operations, explicit
contract failures are `reject` operations, and disclosure assignments
remain `assign` operations whose emitter support records
`disclosure-boundary`. The map operation shape itself is no longer a
blanket blocker: non-disclosure map inserts can pass through the
experimental direct handoff to the raw-artifact stage, while ledger map
writes remain blocked by `ledger-state` and disclosed map writes remain
blocked by `disclosure-boundary`. These rows are implementation work
items for a future raw-ZKIR emitter, not permission to treat
ledger/disclosure circuits as eligible under the current
`pure-deterministic-circuit` gate.
The plan sets
`rawZkirEmitted: false`; downstream tools must not treat it as an
official Midnight ZKIR binary or as a replacement for Compact-generated
`.zkir` / `.bzkir` artifacts. Its purpose is to make the later raw
emitter's input contract explicit and testable before CABOL claims
production raw-ZKIR emission.

`contract.direct-zkir-boundary.json` is the second direct-ZKIR-owned
artifact. It records the public/private proof boundary for every
exported Midnight circuit, including circuits that are ineligible for
the current pure raw-text candidate path. Its top level records
`format: cabol-direct-zkir-boundary`, `artifactKind:
cabol-direct-zkir-proof-boundary`, `officialZkir: false`,
`rawZkirEmitted: false`, `directEmitterAvailable: false`, the source
plan artifact, all ledger-state and witness-storage declarations, proof
circuit names, direct-eligible circuit names, and per-circuit boundary
rows. Each circuit row records public argument boundaries, return
boundary metadata, `proofRequired`, `directEligibleForRawTextCandidate`,
`directIneligibilityReasons`, ledger reads/writes plus typed boundary
entries, witness callbacks with argument/return boundary metadata,
disclosure moves, rejection points, display diagnostics, and source
locations. This artifact is the handoff a future raw ZKIR emitter needs
before it can handle ledger-touching and witness-touching circuits; it
does not make the current pipeline a raw ZKIR emitter.

`contract.direct-zkir-draft.json` is the third direct-ZKIR-owned
artifact. It is also deliberately not named `.zkir`: it is a draft-only
instruction stream derived from `contract.direct-zkir-plan.json` for the
same eligible pure circuits and from skipped circuits' `blockedPlan`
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
operation-specific fields such as assignment target values, return type,
or branch child operation IDs. The draft also allocates a deterministic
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
`draft.map-insert`. Non-disclosure map inserts can now be draft-ready and
continue through wire-program, encoder-input, raw-preview, raw-encoder,
raw-text candidate, and raw-artifact handoff. Map inserts that touch
ledger state or disclose values still keep the enclosing circuit blocked
through `emitterReadiness` reasons such as `ledger-state` or
`disclosure-boundary`; host callbacks remain blocked through
`witness-callback`. Disclosure assignments keep the assignment opcode and
remain blocked through their `emitterReadiness` reasons. This
lets the future raw emitter see the exact operation families without
changing eligibility.

`contract.direct-zkir-wire-program.json` is the fourth
direct-ZKIR-owned artifact. It is an internal wire-program view derived
from `contract.direct-zkir-draft.json` for circuits whose draft is ready.
It records `format: cabol-direct-zkir-wire-program`,
`artifactKind: cabol-internal-wire-program`, `officialZkir: false`,
`rawZkirEmitted: false`, the source plan/draft filenames, emitted
`wireProgramCircuits`, skipped circuits, skipped-circuit
`blockedWireProgram` rows when a blocked draft is available, each ready
circuit's typed `wireTable`, public-input / constant / working wire
groups, return wire IDs, expression and operation instruction orders,
and normalized `wireOpcode` rows such as
`wire.expr.persistent-hash`, `wire.assign`, `wire.return`,
`wire.host-call`, and `wire.map-insert` while retaining the source draft
instruction beside each row. It also records `readyForEncoder` and a
`wireValidation` object at both the top level and per circuit. The
validation object
checks `supportedWireOpcodes`, `resolvedWireReferences`, instruction
counts, `unsupportedWireOpcodes`, and `unknownWireReferences`; a ready
draft that still contains a `wire.unsupported:*` opcode or a
`wire-unknown:*` reference changes the artifact status to
`blocked-by-wire-validation`.
This is the first emitter-owned lowering artifact after the draft. It is
useful for property replay, direct-emitter experiments, and future
encoding work, but it is still not official Midnight ZKIR and must not
be submitted or used in place of Compact-generated
`.zkir` / `.bzkir` files.

`contract.direct-zkir-encoder-input.json` is the fifth
direct-ZKIR-owned artifact. It is derived from the validated internal
wire program and strips the debug-heavy source draft instruction bodies
down to an encoder-facing handoff while preserving compact
`sourceInstructionRef` pointers back to the wire-program artifact. Each
ref records the source artifact path, source instruction ID, wire/draft
opcodes, and an md5 digest of the original full `sourceInstruction`
object, giving a stable fingerprint without copying debug-heavy source
instruction bodies into every downstream handoff. The artifact also
records ordered wires, public-input / constant / working wire IDs,
return wire IDs, normalized wire opcodes, input/output wire IDs, and
expression/operation identity metadata. Its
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
types, slice bounds plus source type, branch operation IDs, map-lookup
inputs plus map/key types, property receiver types, method-call
receiver/needle types and inputs, indexed receiver/index types and
inputs, bytes-concat component types, data-constr call argument types
and input wires,
map-insert key/value expression IDs and disclosure flags,
host-call targets, arguments, argument types, returning metadata, and
common dependency/input/output wire IDs.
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

`contract.direct-zkir-raw-preview.json` is the sixth
direct-ZKIR-owned artifact. It is derived from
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

`contract.direct-zkir-raw-encoder.json` is the seventh direct-ZKIR-owned
artifact. It is derived from the validated structured preview program,
not from the human preview text. Its purpose is to give the future raw
encoder a machine-facing handoff that is stricter than the preview stream
but still explicitly non-official. It records `format:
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

`contract.direct-zkir-raw-text.json` is the eighth direct-ZKIR-owned
artifact. It is derived from `rawEncoderProgram` rows and emits a
deterministic text candidate for ready pure circuits. Ready circuits get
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
wire IDs, and payload summary.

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

`contract.direct-zkir-raw-artifact.json` is the ninth direct-ZKIR-owned
artifact. It packages validated raw text candidates for ready pure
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
input wire IDs, public input wire rows, return wire IDs, return wire
rows, source boundary artifact path, public input boundary declaration
rows, return boundary metadata, and copied artifact text. The
raw-preview, raw-encoder, and
raw-text-candidate stages propagate `publicInputWireIds`,
`publicInputWires`, `returnWireIds`, and `returnWires` from the
normalized wire table; the final raw-artifact row plus map sidecar
preserve them. The final rows also copy `publicInputBoundaries` from
`contract.direct-zkir-boundary.json` and synthesize `returnBoundary`
from the same circuit boundary row, so consumers can recover both the
wire-level handoff and the ABI declaration shape from the final
experimental artifact. They also copy boundary `rejectionPoints`,
`rejectionPointCount`, `displayDiagnostics`, and
`displayDiagnosticCount`, so local proof failure reporting remains tied
to the final experimental handoff artifact. The wire rows retain
source/Compact names, storage role, type, and expression metadata when
available. Per-row
validation reports `directRawArtifactBoundaryMetadataPresent` and
requires wire IDs, wire rows, public input boundary declarations, and
return boundary metadata before setting `readyForDirectRawArtifact`, so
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
`directRawArtifactPayloadDigestsComplete`. Per-row validation requires the
source raw text candidate to be ready, the copied artifact text to be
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
payload digest, and payload digest algorithm. A complete
`sourceInstructionRef` includes `sourceArtifact`,
`sourceInstructionId`, `sourceInstructionDigest`, and
`sourceInstructionDigestAlgorithm`.
Those checks are reported as
`sourceRawTextCandidateLineMappingFieldsComplete`,
`sourceRawTextCandidateLineMappingKindsComplete`,
`sourceRawTextCandidateInstructionMappingsComplete`,
`sourceRawTextCandidateSourceInstructionRefsComplete`, and detailed
missing/mismatched row arrays. Missing source-instruction refs or
payload digest rows now also block `readyForDirectRawArtifact` through
the corresponding validation booleans. Generated raw-artifact rows must
also compare the candidate-map `sourceInstructionRef` fingerprint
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

`contract.direct-zkir-comparison.json` is the tenth direct-ZKIR-owned
artifact and the first reference-comparison handoff. It ties the direct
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
`directPayloadDigestsComplete`, `directPayloadDigestsMatch`,
`directPayloadDigestsMatchPayloads`, and `directPayloadDigestIntegrity`.
The raw-preview and raw-encoder rows still carry structured
`encoderPayload` objects, so the comparison recomputes their md5 digests
from the payload object and requires them to match
`encoderPayloadDigest` before later digest-only rows can be trusted. The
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
`rawArtifactPublicInputBoundaryCount`, and
`rawArtifactReturnBoundaryPresent`, plus
`rawArtifactRejectionPointCount` and
`rawArtifactDisplayDiagnosticCount`, before a consumer needs to reopen
the full raw-artifact or comparison JSON.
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
`rawArtifactReturnBoundaryPresent`, `rawArtifactRejectionPointCount`,
`rawArtifactDisplayDiagnosticCount`, sidecar digest integrity, and
payload digest plus source-instruction reference integrity. This summary is intentionally separate from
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
ZKIR emitter.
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
`blocked-by-wire-validation`, `blocked-by-raw-preview-readiness`,
`blocked-by-raw-encoder-readiness`,
`blocked-by-raw-text-candidate-readiness`,
`blocked-by-direct-raw-artifact-readiness`,
`blocked-by-direct-sidecar-integrity`,
`blocked-by-direct-payload-digest-integrity`,
`blocked-by-direct-source-instruction-ref-integrity`,
`ready-for-runtime-comparison`, or
`ready-for-byte-comparison`.
Missing managed references for pure direct-eligible circuits are not
compile failures: before the Compact toolchain is invoked, CABOL has the
direct plan/draft/wire program/raw preview/raw encoder/raw text candidate
but no generated runtime reference to compare against. After a
successful pure Compact compile, and only if the wire program reports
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
exact-width, `Uint<N>` values are unsigned with minimum `0`, and
`Field` values require a non-empty field/data payload. Non-byte values
use `null` for `exactByteLength` and `byteLengthPolicy`. `MAP-OF`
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
direct plan, proof-boundary JSON, draft instruction JSON, wire-program
JSON, encoder-input JSON, raw-preview JSON, in-memory raw-preview map
sidecars as path/content pairs plus in-memory raw-preview program
sidecars as path/content pairs, raw-encoder JSON and sidecars,
raw-text-candidate JSON and text/map sidecars, direct raw-artifact JSON
and artifact/map sidecars, direct-ZKIR comparison JSON, and diagnostics
without invoking Compact and without writing `zkir/` or `keys/`
artifacts. The success and error response objects both include the same
direct-ZKIR keys, including `directZkirBoundary`, so editor clients can
preserve a stable schema while reporting parse or target errors. The
direct plan, boundary, draft, wire program, encoder input, raw preview,
raw-preview maps/programs, raw encoder, raw-text candidate text/maps,
raw-artifact files/maps, and comparison returned by the LSP are the same
JSON shapes as
`contract.direct-zkir-plan.json`, `contract.direct-zkir-boundary.json`,
`contract.direct-zkir-draft.json`,
`contract.direct-zkir-wire-program.json`,
`contract.direct-zkir-encoder-input.json`, and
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
for encoder-ready pure circuits. The comparison payload uses the same
`waiting-for-managed-runtime-reference` state for pure direct-eligible
circuits that a filesystem compile reports before Compact runtime
reference artifacts exist. The existing `cabol.compileToUplc` command remains
Cardano-only and returns a target error for Midnight documents, so editor
previews cannot accidentally run the CABOL source through the Cardano
UPLC pipeline.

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
Its
artifact manifest now marks the `commit` circuit as eligible under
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
   The first emitter spike should accept only circuits marked eligible
   for the `pure-deterministic-circuit` scope, compare the raw-ZKIR
   behavior against the Compact-backed pure hash commitment golden, and
   leave ledger/witness/disclosure circuits on the Compact-managed path
   until their ABI and proof-runner conventions are specified.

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
  ZK-FIELD-ELEMENT` are rejected until explicit conversion semantics
  exist; explicit `PIC ... USAGE IS OCTET-VECTOR` declarations must use
  byte-shaped `PIC X(N)`, otherwise report `MIDNIGHT-TYPE-005`;
  explicit `PIC ... USAGE IS COMPUTATIONAL-X` /
  `PIC ... USAGE IS ZK-FIELD-ELEMENT` declarations must use
  `PIC 9(78)`, otherwise report `MIDNIGHT-TYPE-004`;
- overwide entry-point arguments and witness values produce local
  input/proof-setup diagnostics such as `MIDNIGHT-SIZE-001`; tests must
  assert that no proof or transaction artifact is produced and that the
  error is not surfaced as contract-level `REJECT-TRANSACTION`;
- `ENTRY-POINT ... USING` accepts only `LINKAGE SECTION` fields:
  undeclared names report `MIDNIGHT-ENTRY-ARG-001`, and names declared
  in another storage section report `MIDNIGHT-ENTRY-ARG-002`;
- direct `CALL "data-constr-tag"` and `CALL "data-constr-field-*"`
  lower to deterministic Compact expressions rather than witness
  callbacks, and malformed calls report arity / index / `RETURNING`
  diagnostics;
- `MAP-OF BYTESTRING TO INTEGER` ledger declarations render as
  `Map<Bytes<32>, Uint<64>>`, `MAP-NAME(KEY)` source operands render as
  `.lookup(KEY)`, bad key types report `MIDNIGHT-MAP-001`,
  materialized local `OCCURS` key and map-write source operands render
  through guarded finite selection without raw Compact array access, and
  `MOVE VALUE TO MAP-NAME(KEY) WITH DISCLOSURE` renders as
  `.insert(disclose(KEY), disclose(VALUE))`;
- map writes without disclosure report `MIDNIGHT-DISCLOSURE-001`,
  value type mismatches report `MIDNIGHT-TYPE-002`, explicit
  `ADD/SUBTRACT ... WITH DISCLOSURE` over `MAP-OF ... TO INTEGER`
  renders as read-modify-write `.insert(disclose(KEY),
  disclose((MAP.lookup(KEY) +/- SOURCE)))`, including materialized local
  `OCCURS` key/source operands without raw Compact array access, and
  bare or non-INTEGER map arithmetic reports `MIDNIGHT-MAP-002`;
- `MAP-OF` outside `LEDGER-STORAGE` reports `MIDNIGHT-MAP-003` until
  CABOL specifies local/default map values and map-typed entry-point or
  witness ABI semantics for Midnight;
- `PERFORM VARYING key, value IN MAP` under `MIDNIGHT-ZKIR-V1` first
  verifies that `MAP` names a ledger `MAP-OF` declaration: non-ledger
  maps report `MIDNIGHT-MAP-003`, non-map names report a precise
  `MIDNIGHT-MAP-004`, and valid ledger maps report `MIDNIGHT-MAP-004`
  because the current Compact-backed path supports ledger `Map`
  lookup/insert and bounded iteration over sequence values, but CABOL
  does not yet define deterministic ledger-map entry materialization;
- `GOBACK RETURNING value` sets the Compact circuit return type, while
  mixed value-return / empty-exit paths and mismatched value-return
  types report `MIDNIGHT-GOBACK-001`; direct witness-tainted return
  values report `MIDNIGHT-PRIVACY-003`, and witness-tainted branch
  conditions selecting public returns report `MIDNIGHT-PRIVACY-002`;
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
- statically counted `SEARCH` and `SEARCH ALL` lower to nested `if`
  chains, bind the explicit `VARYING` index or the table's `INDEXED BY`
  name at each one-based position, run `AT END` only after all positions
  fail, substitute exact repeated static `OCCURS VALUE` table accesses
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
  materializable, or captured as local snapshots;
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
