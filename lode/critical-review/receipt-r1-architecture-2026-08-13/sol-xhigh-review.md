## R1 architecture verdict

**PASS-to-implement now**, with one correction to the Stage-0 DAG:

- The R1 parser, nominal types, and closed registry machinery can be accepted now.
- The accepted registry must be empty on the current controller HEAD. No language has completed the required P0/P1 route acceptance.
- Adding an accepted profile remains gated by its language P0/P1, and by S-02/L-C3/K2 where applicable.
- R2 product qualification must wait until at least one profile can produce an opaque accepted R1 identity.

This avoids freezing any planned route and removes the apparent `accepted registry → R1` dependency for the parser machinery itself.

The shared SHA prerequisite is available through:

```ocaml
Cabol_common.Sha256.hex_string : string -> string
Cabol_common.Sha256.hex_bytes : bytes -> string
```

Commit `d55677b31` is an ancestor of current HEAD.

## Evidence conclusions

Do not reuse the rejected implementations.

- S-03B used interchangeable string records, MD5, path-dependent provenance, and free-form capability evidence.
- M-V3/M-V4 coupled declarations to synthetic execution, inferred routes from argv, admitted ceremonial mutations, and failed artifact/origin closure.
- M-V5/M-V6 froze nonexistent or wrong routes and confused planned profiles with executable profiles.
- M-V7 found the correct narrow boundary: ID-only authority, immutable canonical snapshots, no caller-created profile authority.
- M-V8 still exposed a generic raw-dictionary digest API, accepted unattached group digests, and admitted `2.0` where an integer was required.

The current v2 parity JSON and checker are inventory truth only. They conflate values such as `0.1.0-rc1 / surface-v2`, assume a selector at `argv[5]`, and require `public_command: null` for every current cell. R1 must not import or modify them.

## Exact R1 model

### Nominal types

Use distinct abstract OCaml types, not aliases:

```ocaml
Language_id.t
Language_version.t
Route_profile_id.t
Cell_id.t
Purpose.t
Operation.t
Specialization_id.t
Sha256_hex.t
```

Closed values:

- `Language_id`: `pascard`, `adabasic`, `cardalog`, `karda`
- `Cell_id`: `fc01`, `fc03`, `fc05`, `native-showcase`
- `Purpose`: `spending`, `minting`, `certifying`, `rewarding`, `voting`, `proposing`
- `Operation`: `compile`, `check`, `eval`, `cost`, `version`

`Language_version` accepts only a bounded ASCII version token such as `0.1.0-rc1`, `2`, or `0.0.0`. It rejects whitespace, `/`, `\`, path components, and conflated route labels.

`Route_profile_id` and `Specialization_id` use bounded lowercase dotted/hyphenated identifiers. They remain different types even if their lexical grammar is similar.

### Raw identity receipt

Exact JSON keys:

```json
{
  "schema": "cabol.family.receipt-identity",
  "format_version": 1,
  "language_id": "pascard",
  "language_version": "0.1.0-rc1",
  "route_profile_id": "pascard.provisional.syntax-only",
  "cell_id": "native-showcase",
  "purpose": "spending",
  "operation": "compile",
  "specialization_id": null,
  "route_profile_sha256": "0000000000000000000000000000000000000000000000000000000000000000"
}
```

`specialization_id` is required and is either `null` or one valid nominal ID. It is not a free-form object.

Parsing rules:

- Input is `bytes`, copied before use.
- Maximum size: 16 KiB.
- Require valid UTF-8.
- Reject UTF-8 BOM and raw NUL.
- Require one complete JSON object.
- Reject trailing JSON values.
- Reject duplicate keys, including escape-equivalent duplicates.
- Reject unknown and missing keys.
- Reject booleans, floats, exponent forms, and strings where `format_version` requires the exact JSON integer `1`.
- Reject all free-form fields, including `notes`, `evidence`, `argv`, `command`, `source_path`, and arbitrary `digest`.
- `route_profile_sha256` is syntactically parsed but becomes authoritative only after exact registry comparison.

### Parser/authority split

```ocaml
val parse_raw :
  bytes -> (Parsed.t, error) result

val accept :
  Parsed.t -> (Accepted.t, error) result

val parse_accepted :
  bytes -> (Accepted.t, error) result
```

`Parsed.t` means syntactically valid, untrusted identity. It must never count as receipt evidence.

`Accepted.t` is opaque. Only `accept` can create it, through an ID lookup in the compiled accepted registry. It compares, in fixed order:

1. language;
2. language version;
3. cell;
4. purpose;
5. operation;
6. optional specialization;
7. exact full-profile SHA-256.

Do not expose:

- a route-profile constructor;
- registry mutation or override;
- `accept_with_registry`;
- a generic dictionary digest;
- any API that accepts a caller-supplied `Route_profile.t` as authority.

### Registry profile

Each accepted profile is operation- and cell-specific and owns:

- all nominal identity fields;
- an exact typed argv template, including the executable and every fixed token;
- typed whole-token slots for source, invalid source, artifact roles, runtime input, and fixed-cardinality runtime arguments;
- input/output roles;
- output and publication contract;
- operation-specific exit policy;
- source/map provenance policy;
- capabilities;
- exact route-provenance ID;
- SHA-256 over the complete typed profile.

Literal argv tokens cannot contain placeholder text. Concrete paths are slots, never canonical profile literals. The profile digest must use a private domain-separated, fixed-order, unsigned-64-bit length-prefixed encoder and `Cabol_common.Sha256.hex_bytes`.

The accepted registry is a compiled constant table. On current HEAD it must be exactly empty. Provisional route concepts stay in the Stage-0 inventory and the four architecture reviews. They must not be imported into this module or returned by accepted lookup.

### Canonical identity

Store both:

- `raw_sha256`: SHA-256 of the exact copied input bytes;
- `identity_sha256`: SHA-256 of the normalized typed identity transcript.

Use:

```text
domain = "cabol.family.receipt-identity/v1\0"
field encoding = u64be(name length) || name ||
                 u64be(value length) || value
```

Fixed field order:

```text
format_version
language_id
language_version
route_profile_id
cell_id
purpose
operation
specialization
route_profile_sha256
```

Normalize specialization to `none` or `some:<id>`.

For the compact JSON shown above:

- raw length: `355`
- raw SHA-256: `7c9d98f4d8e7a8ca878061dd77f4d80eb3ba5717e589214519c17c61c63fd9ff`
- identity SHA-256: `b1b1f57b88020b757edfc86823d51b676484a97f867b2dd77d6af4fef2501b83`

Whitespace and key order must change `raw_sha256` but not `identity_sha256`.

## Provisional route concepts

These remain plans, not registry entries:

| Language | Provisional concepts |
|---|---|
| PasCard | V1 Wirth scalar and FC05 check/compile-bundle; V2 FC01/FC03 check/compile-bundle. No accepted public eval profile. |
| AdaBasic | Nested canonical `contract` command family after P0/P1; native `program compile` lacks accepted retained runtime evidence. |
| CardaLog | Legacy compile; bounded-auth operation profiles after P0/P1 + S-02/L-C3; flagship FC01/03/05 compile/plan only, with runtime adapters still missing. |
| Karda | Legacy TABLE compile; FC01/03/05 compile after P0/P1; eval/cost only after S-02 + K2; native remains separate. |

Do not reserve final profile IDs for these concepts in R1.

## R2 handoff

R2 must accept only `Receipt_r1.Accepted.t`. It must not accept:

- `Parsed.t`;
- a route-profile ID string;
- an identity digest string;
- caller-supplied file digests or lengths.

R2 constructs `FileFact` values from exact bytes it reads and binds source, pretty UPLC, compact UPLC, map, output roles, lengths, SHA-256, and publication generation. It defines a new exact raw schema or nests the R1 identity decoder; it must not weaken R1’s unknown-field rejection.

If the accepted registry is still empty, R2 may be designed, but positive product qualification stops. A partial registry permits R2 only for its accepted profiles.

## Paste-ready Luna work order

```markdown
# R1 — clean-room typed receipt identity and accepted-profile registry

Implement the controller-owned R1 receipt slice in a fresh isolated worktree.
This is pure parsing and static authority work. It does not execute, publish,
read files, inspect artifacts, or promote sample-parity cells.

## Read first

Read fully:

- CLAUDE.md and applicable AGENTS.md/CONTEXT.md;
- the active goal attachment;
- lode/language-family/PREREQUISITE-STAGE0-2026-08-13.md;
- lode/critical-review/four-language-prerequisites-architecture-2026-08-13/sol-xhigh-review.md;
- the four `*-prerequisite-architecture-2026-08-13/sol-xhigh-review.md` files;
- lode/FULL-COMPLETION-STATUS.md S-03;
- M-V3 through M-V8 README and Sol review records;
- src/common/sha256.{ml,mli} and test/test_sha256.ml;
- the current v2 parity JSON/checker/wrapper.

Do not open, copy, repair, or cherry-pick rejected S-03 or M-V3 through M-V8
product source. Use their recorded counterexamples as requirements only.

## Base and process

Record BASE, branch, worktree, status, and unrelated dirt before editing.
Use TDD. Capture the initial focused RED result. Make one focused commit only
after green. Never push. Do not add attribution trailers.

One initial Luna implementation attempt is authorized. At most two materially
different evidence-directed repairs are allowed.

## Exact ACL

Only:

- new `src/family_evidence/dune`
- new `src/family_evidence/route_profile.ml`
- new `src/family_evidence/route_profile.mli`
- new `src/family_evidence/receipt_r1.ml`
- new `src/family_evidence/receipt_r1.mli`
- new `test/family/test_receipt_r1.ml`
- additive `test/family/dune`
- additive `Makefile` wiring for phony `test-receipt-r1`

Do not modify frontend, backend, current parity JSON/checker/wrapper/report,
examples, documentation, package dependencies, Nix files, or Blaster.

Create wrapped library `cabol.family_evidence`, depending only on
`cabol.common` and `yojson`.

## Nominal types

Implement distinct abstract types:

- Language_id
- Language_version
- Route_profile_id
- Cell_id
- Purpose
- Operation
- Specialization_id
- Sha256_hex

Do not implement them as exposed string aliases or interchangeable records.

Closed values:

- languages: pascard, adabasic, cardalog, karda
- cells: fc01, fc03, fc05, native-showcase
- purposes: spending, minting, certifying, rewarding, voting, proposing
- operations: compile, check, eval, cost, version

Language versions accept bounded ASCII tokens such as `0.1.0-rc1`, `2`,
and `0.0.0`. Reject whitespace, slash, backslash, path components, and
conflated labels such as `0.1.0-rc1 / surface-v2`.

Route/specialization IDs use bounded lowercase dotted/hyphenated syntax.

## Accepted route profiles

Define an opaque operation- and cell-specific Route_profile.t. It owns:

- nominal identity fields;
- optional specialization;
- complete typed argv template;
- declared input and output roles;
- output/publication contract;
- operation-specific exit policy;
- source/map provenance policy;
- capability set;
- route-provenance ID;
- complete profile SHA-256.

Argv templates contain fixed literals or typed whole-token slots. They include
the executable and every fixed token. Never infer an operation or route from a
token position. Reject literal placeholder substrings, missing/duplicate slots,
undeclared roles, absolute/cwd/temp path literals, and invalid argument
cardinality.

Compute the profile hash privately with a domain-separated, fixed-order,
u64-big-endian length-prefixed transcript and
`Cabol_common.Sha256.hex_bytes`. Expose no generic object/dictionary digest.

Expose accepted lookup by Route_profile_id only. Expose no profile constructor,
registry override, runtime configuration, or caller-supplied registry.

The accepted registry on this BASE must contain exactly zero profiles. Do not
copy provisional route IDs into it. Provisional route concepts remain in the
existing Stage-0 and language-review documents and are non-authoritative.

A later profile-enrollment change must include accepted prerequisite evidence,
the complete profile, an exact positive authorization receipt, every nominal
mismatch mutation, profile-digest sensitivity, and fresh review.

## Raw R1 format

Parse exact raw bytes for:

```json
{"schema":"cabol.family.receipt-identity","format_version":1,"language_id":"pascard","language_version":"0.1.0-rc1","route_profile_id":"pascard.provisional.syntax-only","cell_id":"native-showcase","purpose":"spending","operation":"compile","specialization_id":null,"route_profile_sha256":"0000000000000000000000000000000000000000000000000000000000000000"}
```

Exact keys only:

- schema
- format_version
- language_id
- language_version
- route_profile_id
- cell_id
- purpose
- operation
- specialization_id
- route_profile_sha256

Rules:

- copy the input bytes;
- maximum 16 KiB;
- valid UTF-8 only;
- reject BOM and raw NUL;
- exactly one JSON object;
- reject duplicate, unknown, and missing fields;
- `format_version` is exactly JSON Integer 1;
- reject bool, Float, exponent, string, or integer-literal alternatives;
- specialization is exactly null or one valid nominal ID string;
- SHA-256 is exactly 64 lowercase hex characters;
- store no Yojson/raw dictionary as authority;
- reject free-form evidence, notes, argv, path, command, and digest fields.

## API and trust boundary

Expose:

```ocaml
parse_raw : bytes -> (Parsed.t, error) result
accept : Parsed.t -> (Accepted.t, error) result
parse_accepted : bytes -> (Accepted.t, error) result
```

Parsed.t is opaque and explicitly untrusted. Accepted.t is opaque and can be
created only by exact accepted-registry lookup.

Authorization compares language, version, cell, purpose, operation,
specialization, and complete profile SHA-256 in a fixed order.

Expose defensive-copy/raw and typed accessors as needed. Store:

- exact raw SHA-256;
- normalized identity transcript bytes;
- normalized identity SHA-256.

No consumer may treat Parsed.t, raw digest, identity digest, or profile ID text
as accepted authority.

Use stable typed errors with JSON paths and codes for:

- input too large;
- invalid UTF-8/BOM/NUL;
- invalid JSON;
- non-object root;
- duplicate field;
- unknown field;
- missing field;
- wrong type;
- unsupported format;
- invalid nominal value;
- invalid SHA-256;
- unknown accepted profile;
- accepted-profile mismatch.

Validation precedence is bytes, JSON/root, duplicates, unknown keys, missing
keys, fixed-order field typing, nominal validation, registry lookup, profile
comparison.

## Canonical identity transcript

Use domain:

```text
cabol.family.receipt-identity/v1\0
```

Encode each name and value as unsigned 64-bit big-endian length plus bytes, in
this order:

1. format_version
2. language_id
3. language_version
4. route_profile_id
5. cell_id
6. purpose
7. operation
8. specialization
9. route_profile_sha256

Normalize specialization as `none` or `some:<id>`.

For the exact compact JSON above assert:

- raw length 355
- raw SHA-256
  `7c9d98f4d8e7a8ca878061dd77f4d80eb3ba5717e589214519c17c61c63fd9ff`
- identity SHA-256
  `b1b1f57b88020b757edfc86823d51b676484a97f867b2dd77d6af4fef2501b83`

Whitespace/key-order variants have different raw digests and the same identity
digest.

## Red/green tests

Write tests first.

Positive parser controls:

1. exact compact golden above;
2. all four languages;
3. all four cells;
4. all six purposes;
5. all five operations;
6. null and valid specialization;
7. whitespace and key-order variation;
8. copied input remains stable after caller mutates the original Bytes value;
9. raw and normalized golden digests.

Negative and mutation controls:

1. empty, oversized, invalid UTF-8, BOM, NUL, malformed, trailing second JSON;
2. array/string/null roots;
3. duplicate every field, including escape-equivalent duplicate names;
4. omit every field one at a time;
5. add `evidence`, `notes`, `argv`, `source_path`, `checkout_root`, and arbitrary digest fields;
6. wrong JSON type for every field;
7. format versions false, 1.0, 1e0, "1", 0, 2, and oversized integer;
8. unknown/mixed-case language, cell, purpose, and operation;
9. empty, path-like, whitespace, uppercase, and oversized profile/specialization IDs;
10. empty/conflated/path-like language versions;
11. uppercase, short, long, and nonhex SHA-256;
12. every nominal-slot swap;
13. valid syntax with unknown profile rejects authorization;
14. accepted-registry count is exactly zero and no syntax-only receipt is accepted.

Add a registry-invariant loop which, once profiles exist, verifies every entry
has a complete path-independent argv/profile contract and that an exact
generated identity accepts while each single-field mutation rejects. Pair the
currently vacuous loop with the explicit zero-count assertion.

## Pure-R1 prohibition

Production R1 code must not import or call Unix, processes, signals, threads,
temporary files, environment variables, clocks, random values, filesystem
reads/writes, compilers, PluC, or publication code.

Do not add a receipt producer, runner, artifact FileFact, runtime outcome,
cost, Flat, comparison, or publication implementation. Those are R2-R5/D1-D3.

Do not modify or import the current parity checker. Do not promote a cell.

## Bounded gates

Run:

```sh
timeout 1200 nix develop -c dune build test/family/test_receipt_r1.exe
timeout 1200 nix develop -c dune exec test/family/test_receipt_r1.exe -- -runner sequential
timeout 1200 nix develop -c make test-receipt-r1
timeout 1200 nix develop -c make test-sha256
timeout 1200 nix develop -c dune build @install
timeout 1200 make test-language-sample-parity-self-test
timeout 1200 make test-language-sample-parity-audit
timeout 1200 make check-language-sample-parity-generated
timeout 1200 make test-language-sample-parity
```

The final completeness target must remain exit 2 with exactly
0 example / 16 test-only / 0 absent.

Also run:

- Python/shell syntax only for unchanged parity tools if needed;
- `git diff --check`;
- exact ACL check from BASE, including untracked files;
- static scan for prohibited process/filesystem/environment/time/random code;
- scan for generic dictionary-digest APIs and exposed profile constructors;
- scan for attribution trailers;
- byte-identity check for current parity JSON/checker/wrapper/report.

The focused R1 gate and `test-sha256` are mandatory. Full four-FE suites are
deferred to later receipt integration because R1 has no FE or backend
dependency.

Obtain a fresh cleared-context Sol xhigh receipt trust-boundary review.

## Stop rules

STOP and reject on:

- any accepted profile entry on this BASE;
- any provisional route represented as executable authority;
- caller-created profile authority or mutable registry;
- public generic digest over arbitrary dictionaries;
- exposed raw records whose nominal slots are interchangeable;
- float/bool acceptance as Integer;
- missing/unknown/duplicate/free-form field acceptance;
- path/cwd/temp/PID/time/random-dependent canonical bytes;
- process, filesystem, live evidence, or publication work;
- current v2 parity-file drift;
- false claim that Parsed.t or an empty registry is accepted evidence;
- out-of-ACL edits, test weakening, non-PASS review, or exhausted attempts.

## Claim on PASS

R1 PASS means only:

- strict raw identity parsing;
- distinct nominal types;
- an opaque accepted-authority boundary;
- a path-independent identity digest;
- a closed accepted registry that is honestly empty.

It does not close S-03, R2-R5, S-04/D1-D3, any public route, any receipt bundle,
any runtime/cost/Flat claim, or any parity cell.
```

**Final verdict: PASS-to-implement R1 now, only with the empty accepted registry and the pure parser/authority boundary above.**
