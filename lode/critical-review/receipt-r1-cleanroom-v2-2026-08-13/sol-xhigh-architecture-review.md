## Verdict: PASS-to-dispatch for a fresh R1-A successor

This is an architecture verdict only. It is not R1-A acceptance.

Current controller boundary:

- HEAD: `3828fa5558016f3dbb89bbd18b9ab7aafae4d680`
- Branch: `audit/2026-06-17-findings`
- Tracked tree: clean
- Unrelated untracked state: extensive and preserved
- Current HEAD has no `src/family_evidence/`, R1 tests, or R1 API-boundary script.
- The manifest still records `0 example / 16 test-only / 0 absent`.
- The rejected `fe347bda`, `febbba2f`, and `99b992da6..cb0e4e162` product code must remain unopened, uncopied, unrepaired, and unmerged.
- All four indexed review byte counts and SHA-256 values match their README.

The first exact programme blocker is the missing accepted R1-A. R1-B, R2–R5, D1–D3, and promotion remain blocked.

## Architecture decision

Use one standard installed Dune library with one authority-bearing compilation unit:

```lisp
(library
 (name cabol_family_evidence)
 (public_name cabol.family_evidence)
 (wrapped true)
 (modules cabol_family_evidence)
 (libraries cabol.common yojson))
```

Files:

```text
src/family_evidence/dune
src/family_evidence/cabol_family_evidence.ml
src/family_evidence/cabol_family_evidence.mli
```

`cabol_family_evidence.ml` contains hidden nested implementation modules. Its `.mli` exposes only the public nominal, profile, and receipt APIs.

Do not use:

- `private_modules`;
- a second core library;
- `route_profile_core` or `receipt_r1_core` compilation units;
- a public or private functor CMI;
- manual install stanzas;
- a bytecode-only facade.

This directly addresses both failed packaging approaches:

- Dune `private_modules` installed authority-bearing CMIs under `.private`.
- Manual installation removed the findlib package and native archive.

One internal `Production_authority.registry = []` value must feed both public lookup and receipt authorization. Private constructors, validators, synthetic profiles, and authorization helpers remain nested behind the root `.mli`.

## Paste-ready R1-A work-order requirements

### Base, process, and attempts

1. Create a fresh isolated worktree from the controller HEAD recorded at dispatch.
2. Do not inspect rejected candidate source, candidate worktrees, or candidate commits.
3. The only reusable material is the requirements and counterexamples in the accepted review dossier.
4. Use TDD. Record a focused RED before production implementation.
5. Authorize one initial Luna implementation and at most two materially different, evidence-directed repairs.
6. A dispatcher exit of zero is not acceptance.
7. Stop after the second repair if any blocker remains.
8. Never push and never add attribution trailers.

### Exact product ACL

Only:

```text
src/family_evidence/dune
src/family_evidence/cabol_family_evidence.ml
src/family_evidence/cabol_family_evidence.mli
test/family/test_receipt_r1.ml
scripts/test/family/test_receipt_r1_api_boundary.sh
test/family/dune                         # additive only
Makefile                                 # additive phony targets only
```

The single authority compilation unit is an intentional sealing exception to the usual small-file preference.

No frontend, backend, parity, examples, documentation, Nix, package metadata, driver, process, publication, or Blaster changes are allowed.

### Public package and API

The external root is `Cabol_family_evidence`.

Expose eight distinct abstract nominal modules:

```ocaml
Language_id
Language_version
Route_profile_id
Cell_id
Purpose
Operation
Specialization_id
Sha256_hex
```

Each exposes only checked conversion, string projection, and equality. No representation or unchecked constructor is public.

Expose:

```ocaml
module Route_profile : sig
  type t
  type invariant_report

  val accepted_lookup : Route_profile_id.t -> t option
  val accepted_profile_count : unit -> int
  val accepted_registry_invariants_hold : unit -> bool
  val accepted_registry_invariant_report : unit -> invariant_report
end
```

The invariant report may expose counts and booleans, but never profiles, constructors, registries, or authorities. It must prove that the internal audit was non-vacuous.

Expose:

```ocaml
module Receipt_r1 : sig
  type error
  type error_code

  val error_code : error -> error_code
  val error_path : error -> string option

  module Parsed : sig
    type t
    (* typed identity accessors; defensive raw/transcript copies *)
  end

  module Accepted : sig
    type t
    (* accepted typed identity and digest accessors only *)
  end

  val parse_raw : bytes -> (Parsed.t, error) result
  val accept : Parsed.t -> (Accepted.t, error) result
  val parse_accepted : bytes -> (Accepted.t, error) result
end
```

Do not expose:

- profile or registry constructors;
- registry enumeration or injection;
- functors;
- `For_test`;
- generic sealing;
- arbitrary dictionary/object digest functions;
- a Yojson tree or raw dictionary;
- an internal identity matcher;
- any API accepting caller-supplied registry state.

### Nominal syntax

Use these exact domains:

- Languages: `pascard`, `adabasic`, `cardalog`, `karda`.
- Cells: `fc01`, `fc03`, `fc05`, `native-showcase`.
- Purposes: `spending`, `minting`, `certifying`, `rewarding`, `voting`, `proposing`.
- Operations: `compile`, `check`, `eval`, `cost`, `version`.
- SHA-256: exactly 64 lowercase hexadecimal characters.
- Route and specialization IDs: 1–128 ASCII bytes matching lower-case dotted/hyphenated components, equivalent to `[a-z0-9]+([.-][a-z0-9]+)*`.
- Language versions: 1–64 ASCII bytes; first and last characters alphanumeric; internal characters only alphanumeric, `.` or `-`. Accept `2`, `0.0.0`, and `0.1.0-rc1`. Reject whitespace, control bytes, slash, backslash, `~`, empty components, `.`/`..`, and conflated labels such as `0.1.0-rc1 / surface-v2`.

### Strict raw JSON

Retain exactly these ten fields:

1. `schema`
2. `format_version`
3. `language_id`
4. `language_version`
5. `route_profile_id`
6. `cell_id`
7. `purpose`
8. `operation`
9. `specialization_id`
10. `route_profile_sha256`

The parser must accept exactly one RFC-style JSON value, surrounded only by JSON whitespace: space, tab, LF, or CR.

`Yojson.Safe.from_string` alone is forbidden because it accepts comments and other extensions. Add a bounded strict lexical/grammar validation pass before converting with Yojson. It must reject, outside strings:

- `//` and `/* ... */` comments in leading, interior, or trailing positions;
- tuples and variants;
- trailing commas;
- unquoted keys;
- `NaN`, infinities, and other non-JSON literals;
- a second JSON value;
- non-JSON whitespace.

Comment-looking text inside JSON strings must remain valid.

The root must be one object. Preserve decoded duplicate names, including escape-equivalent names such as `language_id` and `language_\u0069d`.

### Exact validation precedence

Use this order without interleaving:

1. Copy caller bytes.
2. Reject length greater than 16,384 bytes.
3. Reject UTF-8 BOM.
4. Reject raw NUL.
5. Reject invalid UTF-8.
6. Validate strict single-value JSON syntax.
7. Parse and require an object root.
8. Reject decoded duplicate keys in source order.
9. Reject unknown keys in source order.
10. Reject missing keys in the fixed ten-field order above.
11. Type-check all ten fields in that same fixed order. Perform no schema, format, or nominal validation yet.
12. Validate exact schema.
13. Validate exact integer format version `1`.
14. Validate the eight nominal values in this order:
    `language_id`, `language_version`, `route_profile_id`, `cell_id`,
    `purpose`, `operation`, `specialization_id`, `route_profile_sha256`.
15. Construct the typed identity, transcript, and hashes.
16. On `accept`, perform registry lookup by route ID.
17. Compare language, version, route ID, cell, purpose, operation,
    specialization, and complete profile digest in fixed order.

An invalid earlier nominal must never hide a later wrong JSON type.

Use stable codes equivalent to:

```text
input-too-large
bom-forbidden
nul-forbidden
invalid-utf8
invalid-json
non-object-root
duplicate-field
unknown-field
missing-field
wrong-type
unsupported-schema
unsupported-format
invalid-nominal-value
invalid-sha256
unknown-accepted-profile
accepted-profile-mismatch
```

Use `$` for whole-input/root failures and `$.field_name` for field failures.

### Raw identity goldens

Retain the exact compact JSON from the original R1 work order and assert:

```text
raw bytes: 355
raw SHA-256:
7c9d98f4d8e7a8ca878061dd77f4d80eb3ba5717e589214519c17c61c63fd9ff

identity SHA-256:
b1b1f57b88020b757edfc86823d51b676484a97f867b2dd77d6af4fef2501b83
```

Retain domain:

```text
cabol.family.receipt-identity/v1\0
```

Encode the nine normalized identity name/value pairs in the existing order with unsigned u64 big-endian length prefixes. Normalize specialization as `none` or `some:<id>`.

Whitespace and key-order changes must alter the raw digest but not the identity digest. All returned bytes must be defensive copies.

### Complete private profile model

The complete profile digest must cover, in fixed order:

- all receipt identity fields except the stored profile digest;
- source suffix;
- case classes;
- complete argv template;
- unique typed slots;
- slot direction, role, cardinality, and path policy;
- explicit executable token and `Search_captured_path` policy;
- input and output roles;
- publication contract;
- operation-specific exit policy;
- source/map provenance policy;
- exact capability set;
- route-provenance ID;
- optional specialization.

Use a private domain-separated transcript with typed tags, canonical set ordering, u64 big-endian lengths, and `Cabol_common.Sha256.hex_bytes`. Include every field except the stored digest itself.

Argv template rules:

- Each token is a fixed literal or a whole-token typed slot.
- The first token is a checked bare executable literal.
- Reject empty literals, control bytes, NUL, `/`, `\`, leading `~`, `"."`, `".."`, cwd/temp material, and placeholder substrings.
- Dynamic paths are slots, never literals.
- Slot IDs are unique.
- Each declared argv slot occurs exactly once.
- Reject undeclared, duplicate, missing, wrong-direction, wrong-role, zero-cardinality, and inconsistent path-policy slots.
- Never infer operation, selector, or route from token position.

### Required valid profile shapes

The sealed internal model must positively validate six neutral profiles spanning all five operations:

1. Compile, artifact-only, atomic artifact publication.
2. Compile, artifact plus map, atomic two-output publication with source/map provenance.
3. Check.
4. Eval.
5. Cost.
6. Version.

Compile must reject map-only output and non-atomic artifact/map publication.

At least one compile profile must contain:

```text
case classes: Positive, Negative, Invalid
one Source slot
one Invalid_source slot
one Artifact_output slot
one Map_output slot
exactly one Capability_invalid_source
```

Capability derivation must use set union, not list concatenation. The `Invalid` case and `Invalid_source` role may both imply the same capability, but the derived result contains it once.

Require:

```text
Invalid case
iff exactly one Invalid_source input role and slot
iff Capability_invalid_source is present
```

Declared capability values must be duplicate-free and equal to the complete derived set. Reject both missing capabilities and overclaims, including `Capability_eval` on a compile profile.

The artifact-only and artifact-plus-map shapes must each have a distinct valid digest and matching exact roles, provenance, and publication contract.

### One production authority and executable registry audit

Inside the hidden implementation:

```ocaml
module Production_authority = struct
  let registry = []
end
```

Both `Route_profile.accepted_lookup` and `Receipt_r1.accept` must use this exact value.

The production registry count is exactly zero.

One internal `validate_registry` implementation must validate both production and sealed neutral registries. It must enforce:

- unique route-profile IDs;
- complete structural validity;
- exact stored digest;
- deterministic lookup;
- exact generated identity acceptance;
- rejection of individual mutations to language, version, route ID, cell,
  purpose, operation, specialization, and profile digest.

The sealed model audit must exercise six valid profiles and 48 single-field authorization mutations. It must also prove duplicate-ID rejection and all profile-shape/capability/path mutations.

`accepted_registry_invariants_hold` must include the nonempty sealed audit. It must not reduce to `List.for_all []`.

Synthetic profiles must never enter `Production_authority.registry`, public lookup, or receipt acceptance.

### Ten fields, eight nominal types, and 56 swaps

Runtime tests must cover every raw field for:

- duplicate;
- escaped duplicate where applicable;
- missing;
- wrong JSON type.

Add two-wrong-type tests proving the fixed ten-field order. Add combined schema/format/nominal versus wrong-type tests proving the phase split.

Generate all `8 × 7 = 56` ordered cross-nominal compile-failure probes against the installed package. Each probe must:

- obtain valid values through public checked nominal parsers;
- pass source type `A.t` where target type `B.t` is required;
- fail compilation;
- match the expected OCaml diagnostic naming both nominal types.

A nonzero exit for an unrelated missing package/module or syntax failure is not a passing probe. Add same-type positive compile controls.

### Installed-package and sealing probes

`test_receipt_r1_api_boundary.sh` must run after `dune build @install`.

Use:

```sh
OCAMLPATH="$PWD/_build/install/default/lib${OCAMLPATH:+:$OCAMLPATH}"
export OCAMLPATH
```

Require:

```sh
ocamlfind query cabol.family_evidence
```

Require installed artifacts for the normal Dune package:

```text
cabol_family_evidence.cmi
cabol_family_evidence.cma
cabol_family_evidence.cmxa
cabol_family_evidence.a
```

Require `META` byte and native archive entries.

Compile and run an external public API probe with both:

```sh
ocamlfind ocamlc \
  -package cabol.family_evidence -linkpkg \
  -o probe.byte probe.ml

ocamlfind ocamlopt \
  -package cabol.family_evidence -linkpkg \
  -o probe.native probe.ml
```

The probe must parse the golden, verify count zero, and observe unknown-profile rejection.

The boundary script must:

- scan the real `@install` tree with `find -L`;
- repeat the scan through a symlink to the installed package directory;
- inspect `.private` directories, including symlinked contents;
- use case-insensitive artifact-name checks;
- not rely on `-type f` without following symlinks;
- reject any authority-bearing CMI or import path;
- compile negative probes against both the normal and symlinked include paths.

Negative probes must fail specifically when trying to access:

- core module names;
- functors;
- profile constructors;
- sealing helpers;
- registry injection;
- mutable authority;
- generic digest helpers;
- nominal representation constructors.

Do not use `Obj.magic` as an attack or defense criterion.

### Strict-JSON tests

At minimum include:

- empty input;
- leading and trailing `//` comments;
- leading and trailing `/* ... */` comments;
- comments between fields;
- comment markers inside strings as positive controls;
- multiple root values;
- tuples, variants, trailing commas, unquoted keys, NaN, and infinity;
- JSON whitespace positive controls;
- non-JSON whitespace rejection;
- empty, exact 16,384-byte, and 16,385-byte cases;
- BOM, NUL, invalid UTF-8;
- root array, string, number, Boolean, and null.

### Pure-R1 prohibition

Production R1-A must not import or use:

- Unix;
- filesystem operations;
- processes, signals, or threads;
- environment variables;
- clocks, PIDs, randomness, or temporary paths;
- compilers or PluC;
- publication;
- runtime outcomes;
- cost or Flat data;
- parity checker state.

No cell may be promoted and no route may be enrolled.

### Bounded gates

Run sequentially:

```sh
timeout 1200 nix develop -c dune build @install test/family/test_receipt_r1.exe
timeout 1200 nix develop -c dune exec test/family/test_receipt_r1.exe -- -runner sequential
timeout 1200 nix develop -c make test-receipt-r1
timeout 1200 nix develop -c make test-receipt-r1-api-boundary
timeout 1200 nix develop -c make test-sha256
timeout 1200 nix develop -c dune build @install

timeout 1200 nix develop -c make test-language-sample-parity-self-test
timeout 1200 nix develop -c make test-language-sample-parity-audit
timeout 1200 nix develop -c make check-language-sample-parity-generated
timeout 1200 nix develop -c make test-language-sample-parity
```

The last command must remain exit 2 with exactly:

```text
0 example
16 test-only
0 absent
```

Also require:

- exact ACL check, including new untracked paths;
- byte identity of parity JSON, checker, wrapper, and generated report against BASE;
- static prohibited-import/API scans;
- package artifact and CMI scans;
- `bash -n` on the boundary script;
- `git diff --check`;
- attribution scan;
- fresh cleared-context Sol xhigh review.

## Exact R1-A / R1-B boundary

R1-A owns and freezes:

- the installed package;
- eight nominal types;
- strict raw parser;
- phase precedence;
- raw and identity digests;
- the complete private profile model;
- profile digest semantics;
- sealed production authority;
- empty production registry;
- artifact-only and artifact-plus-map compile shapes;
- exact capability derivation;
- internal non-vacuous registry audit.

R1-A does not expose D1 binding or execution views.

R1-B starts only from an integrated Sol-PASS R1-A commit. It adds the nested public `Route_profile_d1` API to the same root compilation unit. It may expose immutable source suffix, case, slot, role, publication, provenance, exit, capability, and complete-digest views, plus typed bindings and whole-token argv instantiation.

R1-B must not change:

- the ten-field raw format;
- raw or identity goldens;
- nominal parsing;
- error precedence;
- profile fields;
- profile transcript order or digest;
- profile validation;
- production registry count or contents;
- authority sealing.

R1-B performs no filesystem access, path resolution, process execution, manifest parsing, or publication. D1 cannot start until R1-B separately passes review.

## One justified gate replacement

Replace the earlier “separate workspace-private core library plus test-only authority” mechanism with the single installed root compilation unit and hidden sealed model audit.

This does not weaken the safety property:

- The current pinned Dune installs `private_modules` CMIs, so the old mechanism exposed authority.
- The single-root design leaves no authority-bearing subordinate CMI to import through `.private` or a symlink.
- The same compiled validator still executes against a nonempty six-profile model.
- Only audit counts and booleans escape; no synthetic profile or registry value does.
- Production lookup and receipt acceptance remain hard-wired to one empty registry.

No other semantic, parser, packaging, capability, mutation, or review gate should be rationalized.

## First exact stop conditions

Stop and report R1-A Deferred if any of these occurs:

1. Standard Dune `cabol.family_evidence` cannot provide both bytecode and native findlib consumers.
2. Any installed or symlink-reachable CMI exposes authority construction or registry injection.
3. Strict comment-bearing input parses.
4. The coherent Positive/Negative/Invalid map-producing profile is rejected.
5. An extra capability is accepted.
6. Any of the 56 nominal swaps compiles or fails for an unrelated reason.
7. Type and nominal validation interleave.
8. Production registry count is nonzero.
9. Product code is copied from a rejected candidate.
10. The initial plus two repair attempts are exhausted.
11. The final Sol verdict is not PASS.

No files were edited, no builds were run, and nothing was pushed.
