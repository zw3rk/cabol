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
