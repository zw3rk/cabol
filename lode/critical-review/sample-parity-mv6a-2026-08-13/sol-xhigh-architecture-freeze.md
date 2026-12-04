# M‑V6A clean-room architecture freeze

Date: 2026-08-13  
Verdict: **PASS — implementation may start only against this freeze.**

This is an architecture verdict, not product acceptance. I made no edits, commits, or pushes.

## 1. Reviewed base and accepted truth

Effective controller base:

```text
63becb98c
```

Architecture evidence base:

```text
00acd6e0a
```

The only tracked change between those commits is:

```text
A lode/language-family/GOAL-SAMPLE-PARITY-MV6-CLEANROOM-2026-08-13.md
```

No parity product path changed. The worktree contains extensive unrelated untracked files. They must remain untouched.

Applicable repository instructions consist of the root `CLAUDE.md`; no repository `CONTEXT.md` exists. I reviewed the M‑V5 and M‑V6 goals, M‑V3/M‑V4/M‑V5A dossiers, the M‑V5A follow-on Sol review, current v2 files, remaining work orders, current public parser entry points, and current schema-v2 checker behavior.

Accepted truth remains:

```text
schema v2
example = 0
test-only = 16
absent = 0
completeness = RED
```

The four frozen v2 files have these exact identities:

| Path | Git blob | SHA-256 |
|---|---|---|
| `test/family/language_sample_parity.json` | `1e8e55d5cc43b80f7d1f9c0ef4c5d9640ec2d551` | `04af6ce1f88f27bc38b48b7f822ff3697fac335721acfec245b0785501e8190f` |
| `scripts/test/family/check_language_sample_parity.py` | `c77c93134c503050374801f271ba530eabac6512` | `4d24d6c83088d49ba357f7de6704d71051bf6e206047b1f524f7baa08f4bf713` |
| `scripts/test/family/test_language_sample_parity.sh` | `678b89cd130c7d44b35a5f83eb80e07ebd0d806a` | `2e93172e52d12015a1eca270381e631cf8d3dba9809c9f52a1ac53cefb5fa650` |
| `lode/language-family/SAMPLE-CONTRACT-PARITY.md` | `155a6b0af8973e5092d1b0822c73f5bf64297440` | `af92349e5e94ead06f3247cadcd589efba121d46c8cf089097ecb1751d36e95c` |

The current checker freezes this public prefix:

```text
dune exec --no-build -- <language>
```

The closed identities are:

```text
languages = pascard, adabasic, cardalog, karda
cells = FC01, FC03, FC05, native-showcase
states = example, test-only, absent
```

## 2. Product boundary

M‑V6A may create exactly:

```text
scripts/test/family/sample_parity_schema.py
test/family/test_sample_parity_schema.py
```

It must not modify or import the v2 manifest, checker, wrapper, or report.

The product module is a static authority validator. It may read declared source and invalid-source bytes below `root`. It must not:

- execute a process;
- parse or create a runtime receipt;
- inspect generated output files;
- use `subprocess`, signals, selectors, threads, process groups, `lstat`, inode or link checks;
- create fake tools or alter `PATH`;
- use an environment-controlled mode;
- contain a fixture bypass or private validation route;
- claim live execution, observation, cleanup, cost, Flat, or determinism.

The test file may read the four legacy files to verify byte identity. It must not import the legacy checker or launch it.

## 3. Canonical primitive shapes

All dictionaries use exact keys. Missing and extra keys reject. Boolean is never accepted as Integer.

### FileFact

```python
{
    "path": "relative/repository/path",
    "length": 123,
    "sha256": "64 lowercase hex characters",
}
```

Laws:

- `path` is nonempty, relative, lexically normalized, below `root`, and contains no `.` or `..` component.
- The target is an existing regular source file for `Sample.sources` and `InvalidCase.source`.
- `length` and `sha256` equal the bytes read from `root/path`.
- Output authorities use the same shape, but M‑V6A validates only their structure and route/path binding. It does not assert that an output exists.
- Source and invalid-source authorities cannot alias by normalized path or exact fact.

### TypedInput

File:

```python
{
    "kind": "file",
    "fact": FileFact,
}
```

Arguments:

```python
{
    "kind": "arguments",
    "argv": ["alice"],
}
```

Unit:

```python
{
    "kind": "unit",
    "cli_tokens": ["--input-unit"],
}
```

Laws:

- `arguments.argv` is an ordered, nonempty list of nonempty strings.
- A route profile fixes argument cardinality and insertion slots.
- Unit tokens must equal the route contract exactly.
- Unit identity is the vector’s `(group_id, group_digest, source membership, typed_input)`, not `cli_tokens` alone.
- The same `["--input-unit"]` is therefore valid in separate source groups.
- File and Arguments support a pure opposite-binding trial.
- Unit never supports an opposite-binding trial.

### CostFact

```python
{
    "kind": "measured",
    "cpu": 123,
    "memory": 45,
    "provenance": {
        "kind": "trial-receipt",
        "trial_id": "id",
        "trial_digest": "64 lowercase hex characters",
    },
}
```

or:

```python
{
    "kind": "Uncosted",
    "reason": "nonempty precise reason",
}
```

`cpu` and `memory` are nonnegative exact Integers. Arbitrary provenance kinds or free-form provenance objects reject.

### FlatFact

```python
{
    "kind": "observed",
    "file": FileFact,
    "provenance": {
        "kind": "sidecar",
        "group_id": "id",
        "group_digest": "64 lowercase hex characters",
    },
}
```

or:

```python
{
    "kind": "Unavailable",
    "reason": "nonempty precise reason",
}
```

Each of `raw`, `validated`, and `double_cbor` is an independent `FlatFact`.

### FingerprintFact

```python
{
    "kind": "sha256",
    "value": "64 lowercase hex characters",
}
```

or:

```python
{
    "kind": "Unavailable",
    "reason": "nonempty precise reason",
}
```

M‑V6A validates future authority shape only. It does not claim the value was observed.

## 4. Exact `RouteProfile`

Use one frozen immutable value type equivalent to:

```python
@dataclass(frozen=True)
class RouteProfile:
    id: str
    availability: Literal["current", "planned"]
    role: Literal["compile", "runtime", "diagnostic"]
    language: Literal["pascard", "adabasic", "cardalog", "karda"]
    language_version: str
    full_argv_template: tuple[str, ...]
    read_roles: tuple[RoleSpec, ...]
    created_roles: tuple[RoleSpec, ...]
    typed_binding_contract: BindingContract
```

A filesystem `RoleSpec` has exact fields:

```python
{
    "name": "source|invalid_source|artifact|map",
    "medium": "filesystem",
    "path_rule": "binding|artifact+.map",
}
```

A future receipt role has exact fields:

```python
{
    "name": "receipt",
    "medium": "stdout",
    "contract": "planned-canonical-receipt",
}
```

Binding contracts are exactly one of:

```python
{"kind": "none"}
```

```python
{
    "kind": "unit",
    "tokens": ["--input-unit"],
    "slots": ["{unit[0]}"],
}
```

```python
{
    "kind": "arguments",
    "count": 1,
    "slots": ["{arguments[0]}"],
}
```

Every complete template starts with exactly:

```python
("dune", "exec", "--no-build", "--", profile.language)
```

The manifest never supplies argv. It supplies a closed profile ID and authority objects. One pure binder resolves placeholders from those authorities.

## 5. Frozen route registry

The registry is closed and immutable. It contains exactly these eleven profiles.

`P(language)` below means:

```text
dune exec --no-build -- language
```

| ID | Availability / role | Language version | Full template after `P(language)` | Reads | Creates |
|---|---|---:|---|---|---|
| `adabasic.program.compile.v1` | current / compile | `0.0.0` | `program compile {source} -o {artifact} --source-map` | source | artifact binding; map=`artifact+.map` |
| `adabasic.check.v1` | current / diagnostic | `0.0.0` | `check {invalid_source}` | invalid_source | none |
| `adabasic.native.evidence.v1` | planned / runtime | `0.0.0` | `native evidence {source} --artifact {artifact} --map {artifact_map} {unit[0]}` | source, artifact, map | stdout planned receipt only |
| `pascard.compile.v1` | current / compile | `0.1.0-rc1` | `compile {source} --source-map -o {artifact}` | source | artifact binding; map=`artifact+.map` |
| `pascard.check.v1` | current / diagnostic | `0.1.0-rc1` | `check {invalid_source}` | invalid_source | none |
| `pascard.native.evidence.v1` | planned / runtime | `0.1.0-rc1` | `evidence {source} --artifact {artifact} --map {artifact_map} {unit[0]}` | source, artifact, map | stdout planned receipt only |
| `cardalog.native.compile.v1` | current / compile | `0.0.0` | `compile {source} --native bounded-auth -o {artifact} --source-map` | source | artifact binding; map=`artifact+.map` |
| `cardalog.native.check.v1` | current / diagnostic | `0.0.0` | `check {invalid_source} --native bounded-auth` | invalid_source | none |
| `cardalog.native.evidence.v1` | planned / runtime | `0.0.0` | `evidence {source} --native bounded-auth --artifact {artifact} --map {artifact_map} --tx-signer {arguments[0]}` | source, artifact, map | stdout planned receipt only |
| `karda.compile.v1` | current / compile | `0.0.0` | `compile {source} -o {artifact} --map-output {artifact_map}` | source | artifact binding; explicit map binding |
| `karda.compile-diagnostic.v1` | current / diagnostic | `0.0.0` | `compile {invalid_source}` | invalid_source | no filesystem role |

The first ten shapes are direct parser or reviewed-work-order shapes. `karda.compile-diagnostic.v1` is the current parser’s no-output-file compile form, used only as a diagnostic route authority.

The registry must not contain:

```text
pascard.eval.v1
*.karda.evidence.*
any common-FC runtime/evidence selector
the rejected uniform --compact --map --runtime-binding interface
```

Current `karda eval` is intentionally absent. It applies dummy Unit and maps `Unsupported` to exit 0, so it is not parity evidence.

## 6. Binding law

Expose a pure binder equivalent to:

```python
bind_route(
    profile,
    *,
    source=None,
    invalid_source=None,
    artifact=None,
    artifact_map=None,
    typed_input=None,
) -> tuple[str, ...]
```

It must:

1. validate the exact profile prefix;
2. require every declared placeholder exactly once;
3. reject a value for an undeclared placeholder;
4. reject any unresolved placeholder;
5. consume the complete typed input;
6. enforce the profile’s typed-input kind and cardinality;
7. derive AdaBasic/PasCard/CardaLog maps as exact `artifact + ".map"`;
8. require Karda’s explicit map binding;
9. reject normalized source/output aliasing and artifact/map aliasing;
10. reject absolute, escaping, malformed, or unbound output paths;
11. render no flag or token from manifest-controlled free text.

For CardaLog, `Arguments.argv == ["alice"]` renders:

```text
--tx-signer alice
```

The `--tx-signer` literal belongs to the route profile. Only `alice` belongs to the typed input.

For AdaBasic and PasCard, Unit renders the exact one-token suffix:

```text
--input-unit
```

## 7. Exact manifest and authority shapes

### Manifest

```python
{
    "schema": {
        "name": "cabol.language-sample-parity",
        "version": 3,
    },
    "cells": [Cell, ...],
}
```

Generic validation accepts a duplicate-free subset of the closed 16 logical cells. This is required for partial native plans. It does not require a complete repository inventory.

### Cell

```python
{
    "language": "pascard|adabasic|cardalog|karda",
    "cell": "FC01|FC03|FC05|native-showcase",
    "state": "example|test-only|absent",
    "samples": [Sample, ...],
}
```

- `example` requires at least one complete sample.
- `test-only` and `absent` may have no M‑V6A authority sample.
- Logical `(language, cell)` identities cannot repeat.
- Partial FC authority is not accepted: once one FC `(cell, vector-id)` file authority is declared, the equality validator requires all four languages.

### Sample

```python
{
    "id": "sample-id",
    "sources": [FileFact, ...],
    "invalid_case": InvalidCase,
    "artifact_groups": [ArtifactGroup, ...],
    "vectors": [Vector, ...],
}
```

Every declared sample has a nonempty source list and a mandatory `invalid_case`. This resolves the M‑V5A false green. A source-bearing sample can never validate without invalid-source authority.

IDs are nonempty and unique within their owning namespace. Lists preserve authority order. Input data is not mutated.

### InvalidCase

```python
{
    "id": "invalid-id",
    "source": FileFact,
    "diagnostic_profile": "closed profile id",
    "expected_exit": 1,
    "diagnostic": {
        "stream": "stderr",
        "code": "PASC-E2001",
        "span": {
            "path": "same path as source.path",
            "start": {"line": 9, "column": 0},
            "end": {"line": 9, "column": 0},
        },
        "exact_text": "complete expected stderr including final newline",
    },
}
```

Laws:

- Profile role is `diagnostic`.
- Profile language equals the cell language.
- Exit is an exact positive Integer. Zero and Boolean reject.
- Span lines are positive Integers. Columns are nonnegative Integers.
- End is not before start.
- Span path equals the invalid source path.
- `exact_text` is nonempty, newline-terminated UTF-8 text and contains the exact code and rendered location.
- Invalid source differs from every valid sample source.
- Invalid source facts and invalid-case IDs cannot be reused across samples or cells.
- The invalid-case digest includes the diagnostic profile digest.

### ArtifactGroup

```python
{
    "id": "group-id",
    "source_paths": ["path present in Sample.sources", ...],
    "compile_profile": "closed profile id",
    "outputs": {
        "artifact": FileFact,
        "map": FileFact,
    },
    "fingerprint": FingerprintFact,
    "cost_policy": "per-vector",
    "flat": {
        "raw": FlatFact,
        "validated": FlatFact,
        "double_cbor": FlatFact,
    },
    "determinism": {
        "serial_runs": 2,
        "parallel_runs": 2,
    },
}
```

Laws:

- Compile profile role is `compile`.
- Profile language equals the cell language.
- Every group source is an exact member of `Sample.sources`.
- For the frozen profiles, exactly one source is bound.
- Output keys equal the profile’s filesystem created roles.
- Output facts bind the exact rendered paths.
- Derived maps equal `artifact + ".map"`.
- Explicit Karda map may differ, but must be relative and distinct.
- Source, artifact, and map paths are pairwise distinct after lexical normalization.
- M‑V6A does not make inode, symlink, existence, or output-byte observation claims.
- Determinism values are exact policy constants `2` and `2`, not evidence that runs occurred.

### Vector

```python
{
    "id": "vector-id",
    "artifact_group": "group-id",
    "runtime_profile": "closed profile id",
    "input": TypedInput,
    "expected": {
        "process_exit": 0,
        "outcome": {
            "kind": "Success",
            "value": "Unit",
        },
        "diagnostic": {
            "kind": "none",
        },
    },
    "cost": CostFact,
}
```

Failure shape:

```python
{
    "process_exit": 2,
    "outcome": {
        "kind": "Failure",
        "message": "nonempty expected semantic failure",
    },
    "diagnostic": {
        "kind": "exact",
        "stream": "stderr",
        "text": "exact expected diagnostic",
    },
}
```

Laws:

- Runtime profile role is `runtime`.
- Profile language equals the cell language.
- Input kind matches the route binding contract.
- Only exact `Success Unit` with exit 0 is positive.
- Only semantic `Failure` with exit 2 is a valid negative authority.
- `Unsupported`, non-Unit Success, exit 1, exit 3, signals, timeout, setup, cap, provenance, and cleanup outcomes are not vector success/failure shapes.
- Every group and vector is referenced exactly as required; no cross-sample lending or unreferenced authority is allowed.

## 8. Current/planned split

Required public APIs:

```python
validate_manifest_v3_generic(manifest, root) -> ValidatedPlan
assert_current_repository_boundary(
    plan,
    expected_examples,
    expected_test_only,
    expected_absent,
) -> None
require_executable(profile_or_id) -> RouteProfile
```

Rules:

- `validate_manifest_v3_generic` resolves and validates both `current` and `planned` profiles.
- It must never call `require_executable`.
- `require_executable` returns a current profile and rejects a planned profile.
- Later process code must call `require_executable` immediately before launch.
- The current boundary assertion additionally requires the exact Cartesian set of 16 closed cells, not only matching totals.
- Generic validation contains no repository count policy and accepts partial native plans.
- A partial FC file-authority plan rejects until all four languages provide the same authority.

A planned profile is not a bypass and not executable evidence.

## 9. FC authority law

The canonical FC vector inventory remains:

```text
FC01:
  mature-claim-accept
  early-claim-reject
  wrong-claim-reject

FC03:
  two-of-three-accept
  one-of-three-reject
  duplicate-signer-reject
  over-bound-input-reject

FC05:
  claim-accept
  claim-reject
  cancel-accept
  cancel-reject
  unknown-action-reject
```

For every declared FC `(cell, vector-id)`:

- input kind is File;
- pool every occurrence across every language and every sample;
- require all four languages;
- require exact equality of the complete `FileFact`, not only digest or path;
- compare second and later samples as well as `samples[0]`;
- reject one-language divergence;
- reject divergence introduced consistently in all four languages by a second sample;
- reject a missing language;
- native-showcase inputs are excluded from cross-language equality.

Because there is no reviewed common-FC runtime route, expose this as a pure authority-level helper used by the manifest validator:

```python
assert_fc_file_authority_equal(occurrences) -> None
```

Its direct positive/negative tests may use validated typed occurrences without inventing a runtime profile. A complete executable FC example cannot validate until reviewed runtime profiles exist.

## 10. Trial identity

M‑V6A may expose only a pure identity helper:

```python
derive_trial_identity(
    vector,
    *,
    trial_id,
    executed_input,
) -> TrialIdentity
```

- Vector authority and vector digest remain unchanged.
- Trial digest additionally binds `trial_id` and exact executed input.
- File and Arguments allow an opposite executed input.
- Unit rejects an opposite trial.
- No process is run and no outcome is inferred.

## 11. Canonical digest law

Use this exact encoding:

```python
json.dumps(
    authority,
    sort_keys=True,
    separators=(",", ":"),
    ensure_ascii=False,
    allow_nan=False,
).encode("utf-8")
```

Hash bytes are:

```text
b"cabol.sample-parity.v3\0" +
authority_kind.encode("ascii") +
b"\0" +
canonical_json
```

Digest with SHA-256 and return lowercase hex. No trailing newline is hashed.

The authority kind is one of:

```text
route
invalid-case
group
vector
trial
plan
```

Commitments:

- Route digest: ID, availability, role, language, language version, complete argv template, exact read roles, exact created roles and I/O medium, path rules, stdout contract, typed binding contract.
- Invalid-case digest: ID, complete source fact, diagnostic profile ID and route digest, expected exit, stream, code, exact span, exact text.
- Group digest: group ID, ordered complete source facts, compile-profile ID and route digest, rendered argv, output roles and complete facts, fingerprint, cost policy, all Flat policies/facts, serial and parallel policy.
- Vector digest: vector ID, group ID and full group digest, typed input, runtime-profile ID and route digest, rendered argv, exact expected exit/outcome/diagnostic, cost fact.
- Trial digest: trial ID, original vector digest, exact executed input.
- Plan digest: ordered cells, samples, invalid-case digests, group digests, vector digests, closed schema identity.

Hashes are commitments and lookup facts. The normalized authority objects remain the source of truth.

## 12. Individually executable adversarial matrix

The test program must support:

```text
python3 test/family/test_sample_parity_schema.py --list-cases
python3 test/family/test_sample_parity_schema.py --case CASE_ID
python3 test/family/test_sample_parity_schema.py
```

Every listed case runs alone and asserts its intended result or exact `SchemaValidationError` path and diagnostic fragment.

Required case IDs follow.

### Boundary and exact keys

```text
generic-empty-plan
generic-partial-planned-native
generic-one-example
boundary-current-0-16-0
boundary-wrong-count
boundary-missing-logical-cell
closed-unknown-language
closed-unknown-cell
duplicate-logical-cell
root-extra-key
cell-extra-key
sample-extra-key
input-manifest-immutable
```

### Legacy identity

```text
legacy-v2-manifest-byte-identity
legacy-v2-checker-byte-identity
legacy-v2-wrapper-byte-identity
legacy-v2-report-byte-identity
legacy-v2-single-byte-drift-detected
```

Compute Git blob IDs in Python as SHA-1 of:

```text
b"blob " + decimal_length + b"\0" + raw_bytes
```

Do not launch `git`.

### Registry, prefix, roles, and availability

```text
route-registry-exact-inventory
route-all-prefixes-exact
route-prefix-missing-no-build
route-prefix-reordered-separator
route-wrong-language-prefix
route-unknown-profile
route-reject-pascard-eval
route-reject-karda-evidence
route-reject-common-fc-selector
route-planned-validates-generically
route-planned-require-executable-rejects
route-current-require-executable-accepts
route-diagnostic-as-compile
route-compile-as-runtime
route-runtime-as-diagnostic
route-planned-evidence-role-runtime
route-evidence-reads-artifacts
route-evidence-creates-no-filesystem-role
route-evidence-reversed-io-rejected
```

### Binder and output authority

```text
bind-each-frozen-route-exact
bind-missing-placeholder
bind-extra-placeholder
bind-duplicate-placeholder
bind-unresolved-placeholder
bind-wrong-token-order
bind-extra-literal
bind-hidden-outcome-token
bind-invented-uniform-interface
bind-arbitrary-argv-rejected
bind-unconsumed-unit-token
bind-unconsumed-signer
bind-arguments-cardinality
bind-arbitrary-artifact-fact-rejected
bind-arbitrary-derived-map-rejected
bind-artifact-map-alias
bind-source-artifact-alias
bind-absolute-output
bind-escaping-output
bind-required-output-unavailable
```

### Source and invalid case

```text
source-facts-match-root-bytes
source-fictional-length-and-digest
source-group-lending
example-missing-invalid-case-reconstructed
invalid-source-same-as-valid-source
invalid-source-reused-across-samples
invalid-source-reused-across-cells
invalid-profile-wrong-role
invalid-profile-wrong-language
invalid-exit-zero
invalid-exit-bool
invalid-diagnostic-extra-key
invalid-diagnostic-wrong-code
invalid-diagnostic-wrong-path
invalid-diagnostic-wrong-start
invalid-diagnostic-reversed-span
invalid-diagnostic-not-newline-terminated
invalid-case-digest-sensitive
```

`example-missing-invalid-case-reconstructed` is the exact missing M‑V5A counterexample. It must fail specifically at:

```text
manifest.cells[...].samples[...].invalid_case: missing
```

### Tagged values and trials

```text
typed-file-positive
typed-arguments-positive
typed-unit-positive
typed-input-unknown-kind
typed-input-extra-key
typed-input-missing-key
typed-input-bool-as-int
unit-token-distinct-source-groups
unit-opposite-trial-rejected
file-opposite-trial-preserves-vector
arguments-opposite-trial-preserves-vector
cost-measured-positive
cost-uncosted-positive
cost-arbitrary-provenance-rejected
cost-bool-rejected
flat-observed-positive
flat-unavailable-positive
flat-arbitrary-provenance-rejected
flat-three-facts-independent
success-non-unit-rejected
unsupported-outcome-rejected
fatal-exit-as-semantic-negative-rejected
```

### Reference sets and FC equality

```text
group-internal-id-mismatch
vector-internal-id-mismatch
duplicate-group-id
duplicate-vector-id
unreferenced-group
unreferenced-vector
unknown-group-reference
cross-sample-group-lending
fc-equality-all-languages-all-samples
fc-divergence-one-language
fc-divergence-second-sample-one-language
fc-divergence-second-sample-all-languages
fc-missing-language
fc-native-inputs-may-differ
```

### Digest coverage

```text
digest-route-availability
digest-route-role
digest-route-language-version
digest-route-prefix
digest-route-template
digest-route-read-roles
digest-route-created-roles
digest-route-binding-contract
digest-source-fact
digest-invalid-diagnostic
digest-group-id
digest-group-source-membership
digest-group-compile-profile
digest-group-output-authority
digest-group-fingerprint
digest-group-cost-policy
digest-group-flat
digest-group-determinism
digest-vector-id
digest-vector-group
digest-vector-input
digest-vector-runtime-profile
digest-vector-outcome
digest-vector-diagnostic
digest-vector-cost
digest-trial-id
digest-trial-executed-input
```

### Stage-boundary scan

```text
stage-no-subprocess
stage-no-process-control
stage-no-receipt-parser
stage-no-lstat-or-inode
stage-no-fixture-bypass
stage-no-fake-tool-or-path-mutation
stage-no-environment-mode
stage-no-generated-output-inspection
stage-no-live-evidence-claim
stage-acl-exact-two-files
```

## 13. Required gates

Run with hard caps:

```text
timeout 1200 python3 test/family/test_sample_parity_schema.py
timeout 1200 python3 test/family/test_sample_parity_schema.py --list-cases
```

Then run every listed case independently:

```text
timeout 1200 python3 test/family/test_sample_parity_schema.py --case CASE_ID
```

Also run:

```text
python3 -m py_compile \
  scripts/test/family/sample_parity_schema.py \
  test/family/test_sample_parity_schema.py

timeout 1200 make test-language-sample-parity-self-test
timeout 1200 make test-language-sample-parity-audit
timeout 1200 make check-language-sample-parity-generated
timeout 1200 make test-family-portfolio
timeout 1200 make test-family-native-identity
timeout 1200 python3 \
  scripts/test/family/check_language_sample_parity.py --completeness

git diff --check
```

Expected legacy results:

- self-test: exit 0;
- audit: exit 0;
- generated identity: exit 0;
- portfolio: exit 0, 13/13;
- native identity: exit 0, 4/4;
- direct completeness: exit 1 and exactly 16 non-example cells.

The four v2 Git blob IDs and SHA-256 values must remain exactly those in section 1.

## 14. PASS criteria

M‑V6A passes only if all are true:

1. Only the two authorized new files differ.
2. No rejected M‑V3/M‑V4/M‑V5 product source was reused.
3. Aggregate schema tests pass.
4. Every listed case passes independently.
5. Every negative reaches its intended validation branch and checks a precise diagnostic.
6. Generic validation accepts partial current/planned native authority without an executability bypass.
7. `require_executable` rejects planned profiles.
8. The exact route inventory is frozen and contains no invented selector.
9. The reconstructed missing-invalid-source candidate rejects for that reason.
10. Every digest mutation changes its owning digest.
11. FC equality covers every sample occurrence.
12. All four v2 files remain byte-identical.
13. All retained v2 gates have the exact expected results.
14. Direct completeness remains 0/16 RED.
15. Prohibited-code and prohibited-claim scans pass.
16. `git diff --check` and ACL checks pass.
17. The manager independently reproduces the prior false-green mutations.
18. A fresh cleared-context Sol xhigh candidate review returns PASS.
19. No push occurs.

## 15. STOP conditions

Stop M‑V6A immediately on the first:

- legacy byte drift;
- use of a prefix other than `dune exec --no-build -- <language>`;
- `pascard.eval.v1`;
- Karda evidence profile;
- common-FC runtime selector;
- planned profile rejected by generic validation;
- planned profile allowed by `require_executable`;
- diagnostic/runtime/compile role interchange;
- evidence route claiming artifact or map creation;
- manifest-controlled argv;
- unconsumed Unit or signer authority;
- output fact not bound to the selected route;
- missing or reusable invalid-source authority;
- source facts not checked against `root` bytes;
- FC check limited to `samples[0]`;
- Unit opposite trial;
- digest-insensitive authority mutation;
- process, receipt, supervisor, inode, fixture, fake-tool, or live-evidence code;
- false-green named test;
- out-of-ACL edit;
- non-PASS manager or Sol review.

Do not repair by adding a bypass, weakening a test, changing a frozen route, or increasing a cap.

## 16. Explicit uncertainties and downstream stops

These are repository facts, not implementation choices for Luna.

1. **No reviewed Karda parity-evidence route exists.**  
   Current `karda eval` is not acceptable evidence. Do not add a Karda runtime profile.

2. **No reviewed common-FC runtime selector exists.**  
   M‑V6A can validate the pure cross-language file authority law. It cannot validate an executable four-language FC plan.

3. **Future invalid-source execution routes are not fully frozen.**  
   The current parser-backed `check`/diagnostic profiles above are sufficient for M‑V6A structural authority. They do not prove that the future native evidence commands emit the work-order diagnostics. CardaLog’s work order specifically quotes a future `cardalog evidence` diagnostic. Adding a planned diagnostic profile for that route requires a reviewed FE/interface update; it must not be inferred here.

4. **Planned language versions use current parser versions.**  
   If an FE lane changes a public language version, the registry change requires explicit review and digest migration.

5. **Output, measured cost, observed Flat, fingerprint, and determinism values are authority shapes only in M‑V6A.**  
   They become evidence only when later receipt and runner stages compare them with real raw observations.

Consequences:

- M‑V6A implementation is actionable.
- M‑V6B/C may start only after reviewed M‑V6A PASS and within their own scopes.
- **M‑V6D must STOP** until exact reviewed Karda and common-FC runtime profiles exist.
- No real cell may be promoted from M‑V6A structural validation.

Final verdict: **PASS for the frozen two-file M‑V6A implementation architecture. No product acceptance is implied.**
