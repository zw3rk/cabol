**WORK ORDER — Shared Stage 0 reconciliation schema v2**

Controller-owned package. Add truthful representations for unobserved outcomes, empty source inputs and language-neutral occurrence authorities. Preserve strict source provenance and final-closure checks.

Freeze implementation base:

```text
Controller HEAD inspected:
4dd124b7f3b5a206721b9114fb02c130bffe2036

Accepted checker implementation:
4edfdebe471574f98bce23ec407dc0c6d6db6884

Checker SHA-256:
5fa1ea5d3ee41ad59476d4df40b50020d5d5a05ea1474accf603481c5867b99d

Source census pin:
e6827f7ef3aca40b685f08f7de10c36af280540e
```

The current checker and tests equal the accepted implementation. Its 47 tests pass.

Review evidence is retained under:

```text
/tmp/shared-stage0-schema-design-ur6msv3m/
```

Read the active goal and these reviews:

```text
lode/critical-review/stage0-occurrence-checker-4edfdebe4-astra-2026-09-15/REVIEW.md
lode/critical-review/karda-stage0-census-r8-astra-2026-09-15/REVIEW.md
```

No R9 candidate exists yet. R8 remains rejected; this package must not enroll its false semantic records.

**1. Scope and ownership**

Use an isolated controller worktree and branch:

```text
/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915
controller/stage0-ledger-v2-20260915
```

Authorized implementation files:

```text
scripts/test/family/check_locked_surface_migration_ledger.py
scripts/test/family/test_locked_surface_migration_ledger.py
scripts/test/family/locked_surface_occurrence_schema.py                 [new]
scripts/test/family/test_locked_surface_occurrence_schema.py            [new]
scripts/test/family/migrate_locked_surface_reconciliation.py            [new]
lode/language-family/locked-surface-migration-2026-09-14/occurrence-authorities.json [new]
Makefile
```

Keep fixtures inline in the new test module unless their size requires a separately reviewed fixture manifest.

Do not edit frontend code, frontend tests, locked sources, rejected candidates, existing authority bytes or the dirty migration ledger. Migration output goes to scratch files.

**2. Confirm the existing gaps with red tests**

Independent probes established:

- `not-observed` and `unknown` consumer outcomes fail Stage 0 validation.
- A static `source-negative` outcome requires replacement `diagnostic` and `no-artifact` evidence immediately.
- `bytes: 0` fails embedded-program validation.
- Zero-byte assembly components and results fail validation despite correct empty content and hashes.
- A valid Karda occurrence fails the hardcoded `cardalog:<host_path>` ownership check.
- A fully otherwise-final-valid measured row with an unused structured `open_dependencies` entry passes final audit.

Preserve these probes as failing tests before implementation. The final-open case requires an explicit tightening of behavior.

**3. Separate expectations from observations**

Introduce:

```text
reconciliation.schema = "cabol.family.reconciliation/v2"
```

For v2 consumers, replace the ambiguous singular `outcome` with this versioned structure:

```json
{
  "outcomes": {
    "schema": "cabol.family.outcomes/v2",
    "stages": [
      {
        "id": "parse-case-1",
        "phase": "parse",
        "domain": "source-language",
        "expectation": {
          "state": "specified",
          "verdict": "refusal",
          "predicate_ref": "authority:assertion-17"
        },
        "observation": {
          "state": "unobserved",
          "dependency_id": "execution-17"
        }
      }
    ]
  }
}
```

Define closed unions:

- Expectation: `specified` or `unknown`.
- Specified expectation requires a verdict and an authority-bound predicate reference.
- Unknown expectation requires a reason reference and an exact dependency ID; it must not contain a verdict.
- Observation: `observed` or `unobserved`.
- Observed requires an actual verdict and evidence references.
- Unobserved requires an exact dependency ID; it must not contain an actual verdict or execution receipt.

Use semantic verdicts `success`, `refusal` and `runtime-rejection`. Record tool failure, timeout, unavailable tools and skips as execution conditions, never as successful qualification or validator rejection.

Preserve phases independently. Support `preflight`, `preprocess`, `lex`, `parse`, `validate`, `check`, `lower`, `compile`, `assembly`, `runtime`, `publish` and `host-compile`. Keep legacy `source` interpretation explicit during migration; do not silently equate it with checking.

`domain` distinguishes source-language, host-language and artifact operations. An OCaml client compilation refusal must not become a source-language refusal.

The trusted occurrence authority declares the required stage IDs, subject bindings, guards and predicates. Candidate records cannot delete a required stage, change its subject or change its expectation while recomputing their own hashes.

Retain predicates such as “artifacts absent **or** Error diagnostic present” exactly. Do not strengthen OR to AND or turn a broad exception handler into a precise refusal guarantee.

A non-invocation consumer may use an explicit `not-applicable` outcome record only when its authority proves that classification. This is appropriate for an API signature reference or diagnostic string, not an unexecuted compiler call.

**Evidence rules**

Static expectations require source-backed assertion or contract evidence. They do not require fabricated diagnostic output or replacement artifacts.

Observed outcomes require evidence bound to the exact source/product, call instance, phase, tool identity and relevant artifact/runtime inputs. Resolve referenced evidence and verify its bytes and identity. A nonempty string or an arbitrary `{"kind":"artifact"}` object is insufficient proof of an observation.

Use accepted receipt/proof formats where available. Domain-specific semantic verification remains with the independently checked language package; the shared checker verifies its trusted enrollment and exact links. Do not execute arbitrary verifier commands supplied by a candidate.

Source bytes and consumer provenance remain mandatory even when the outcome is unknown.

**4. Define Stage 0 and final semantics explicitly**

| Record | Stage 0 | Final closure |
|---|---|---|
| Specified expectation, unobserved execution | Allowed with source evidence and exact owned execution dependency | Reject until required observation is verified |
| Unknown expectation | Representable with exact reason and owned obligation | Reject |
| Observed expected success/refusal | Require matching subject and verified evidence | Require all applicable qualification evidence |
| Runtime rejection | Keep supported-positive disposition | Require compiled artifact and exact runtime vector evidence |
| Verified non-invocation | Allow authority-backed non-applicability | Allow after its applicable static obligations close |
| Missing source bytes or producer evidence | Reject | Reject |
| Open provenance resolution | Require exact dependency and existing Stage 0 rules | Reject |
| Any remaining open dependency | Retain and report honestly | Reject, including unused entries |

Do not derive `baseline_status: measured` from a static expectation. Derive row closure from its applicable verified obligations.

Do not erase historical expected outcomes when a later execution becomes available. Add the observation and qualification evidence.

Final audit must reject every nonempty `open_dependencies` list, including dependencies unreferenced by consumer resolutions. Apply this consistently with and without reconciliation manifests and authority mappings.

Schema representability does not accept Karda R8’s missing finite sources or 384 analysis gaps. Language-package acceptance continues to require its source-derived inventory and provenance gates.

**5. Admit exact empty source values**

Centralize byte-content validation:

```text
bytes must be an integer, excluding bool
bytes >= 0
sha256 must be a valid lowercase SHA-256
content must exist and decode exactly
decoded length and hash must agree
```

An empty value is:

```json
{
  "bytes": 0,
  "sha256": "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855",
  "encoding": "base64",
  "data": ""
}
```

Require either inline content or an exact resolvable content reference. Absence, `null`, an unresolved reference and an empty value are different states.

Apply the rule to embedded programs, source instances, assembly components/results and virtual-host contents. Remove truthiness checks on byte counts and content.

Preserve separate identities for two empty inputs at different calls. Source-input completeness means the complete supplied input was captured; it does not mean the language parser accepts it.

Do not weaken expression spans. In `compile_auto ""`, the source value has zero bytes, but the host expression and literal syntax have nonempty spans. A zero-byte physical file can have a file extent `[0,0]`; that does not authorize a zero-width AST application.

An empty assembly still needs a real producer and reproducible recipe. Initially represent an empty result through an explicit empty component or a replayed existing operation. Do not accept a missing recipe, missing components or deleted inputs as an empty result.

Required source regression:

```text
test/karda/clients/ox_fl_w2_compile_located_client.ml:47
```

Its empty input is real. Its expected `Invalid_argument` is static evidence until execution is retained.

**6. Replace the single-language authority root with a trusted catalog**

Add a versioned controller-owned catalog:

```text
cabol.family.occurrence-authorities/v1
```

Each entry declares:

```text
authority_id
schema
path
sha256
census_commit
languages
required_reconciliation_schema
source_report_sha256
review_reference
```

Pin the catalog digest in the checker. Derive expected document authority references from this trusted catalog, never from the submitted ledger. Candidate-supplied paths or digests cannot enroll themselves.

Initially enroll only the existing accepted CardaLog authority through a compatibility adapter, preserving its bytes and digest. New language authorities require separate immutable package acceptance and a controller-reviewed catalog update.

Introduce:

```text
cabol.family.occurrence-authority/v2
```

It contains explicit host, sink, occurrence, product and evidence registries. Hash all semantic registries, including typed products and outcome obligations; do not retain the current partial registry digest for v2.

For every occurrence:

- Its language must belong to the catalog entry.
- Its row must exist in the independently expected ledger.
- Its language must belong to that row’s affected languages.
- A physical host must match the row’s actual path and pinned blob.
- Shared rows retain `shared:<path>` ownership.
- A generated host must have an exact derivation from its owning physical host.
- Every expression and argument span must fit the referenced host bytes.
- Every sink and producer must resolve in the correct authority namespace.

Use `(authority_id, local_id)` identities internally. Never confuse source-manifest IDs, occurrence IDs, consumer IDs and product IDs.

Preserve exact authority-to-row equality and coverage checks. Reject missing or extra mappings, duplicate IDs, conflicting aliases and records attached to unrelated rows.

Support multiple authorities on one shared row without granting access to another authority’s products implicitly. Cross-authority references must be explicit and type checked.

**7. Close the immediately related projection gaps**

The other language designs expose these additional requirements:

| Design evidence | Required representation |
|---|---|
| AdaBasic A4G | Original, formatted and reparsed products remain separate; result projections identify exact producers |
| PasCard typed-only APIs | Product consumers must not become fictitious source strings or external inputs |
| CardaLog checked/planned products | Product dependencies and direct constructions require complete provenance |
| CABOL `compile_from_cps` and PasCard source-origin APIs | One call can consume typed products and separate source-origin text |
| Installed clients across languages | Virtual-host bytes and generation edges differ from physical host locations |
| Conditional or weak assertions | Expectations can be guarded, unconstrained or unknown |
| Complex builders and COPY | Rich provenance cannot be replaced by an asserted output literal |

Include the minimum structural support needed here:

- Add generic `resolution.kind: "product"` with an exact product reference.
- Validate product consumers against the trusted authority registry, preserving producer IDs, types, direct-construction exclusivity and cycle rejection.
- Support declared result projections with exact projected types. Do not compare a field projection to the whole function’s return type.
- Give v2 occurrences explicit argument-role records, each with its own resolution. Preserve source text, source origin and typed-input distinctions.
- Represent virtual hosts through exact content plus producer/derivation references and an acyclic origin graph.

Do not implement a general OCaml, formatter, COPY or shell evaluator in this package. Retain complex construction proofs in the accepted language sidecar, bind their exact inputs/results and verify their trusted enrollment. Unsupported or unverified proofs remain explicit dependencies and block final closure.

Keep the source-file manifest separate from the application authority. The former proves file membership; it cannot serve as a product-producer registry.

**8. Backward compatibility and migration**

Maintain a strict v1 reader for existing immutable evidence. Preserve existing authority bytes, IDs, aliases and hashes.

Do not infer that legacy `{"status":"positive"}` means an observed successful execution. Likewise, legacy negative labels do not prove diagnostics were emitted.

The migration tool must:

1. Read explicit input and output paths.
2. Preserve the original record under a migration reference.
3. Convert only facts supported by existing source or execution evidence.
4. Emit exact unresolved migration obligations when expectation or observation cannot be recovered.
5. Refuse conflicting v1/v2 records.
6. Produce deterministic output without modifying the input.

Keep legacy structural validation available. New catalog enrollments require v2 reconciliation. A candidate cannot downgrade an enrolled row to v1 or omit its schema to bypass checks.

Final closure must not accept ambiguous legacy outcomes as observations. Existing records with sufficient evidence can migrate without semantic changes; incomplete records remain open.

Retain the established 47-test regression coverage. Add explicit tests for intentional tightening, especially unused final dependencies and unsupported “observed” claims.

**9. Red/green and adversarial fixtures**

Add focused fixtures for:

- Static expected success and refusal, both unobserved.
- Unknown expectation with a valid owned obligation.
- Missing expectation evidence, missing observation evidence and fabricated receipt references.
- Runtime rejection retaining supported-positive disposition.
- Observed parser success followed by unobserved checker refusal.
- Karda installed split success followed by compilation refusal.
- CABOL’s swallowed `assert_failure` remaining an unconstrained contract.
- Empty direct input, empty assembly component and empty result.
- Empty content versus omitted, null, wrong-length and wrong-hash content.
- Two empty inputs with distinct occurrences.
- Every language’s physical authority and a mixed shared row.
- Generated OCaml host with valid and invalid origin mappings.
- Missing, foreign and duplicated sinks.
- Product projections, valid chains, missing producers and cycles.
- Multi-argument source/product calls.
- Authority deletion, extra mappings and namespace collisions.
- Catalog substitution, schema downgrade and alias conflicts.
- Final unobserved outcomes and every form of remaining open dependency.

Recompute candidate hashes and indexes for coherent mutations. They must still fail when they contradict pinned bytes, trusted authority facts or evidence links.

Positive correction tests must accept truthful replacement of a legacy guessed outcome with a specified-but-unobserved record. They must also accept subsequently verified observations without requiring whole-report equality.

**10. Commands and immutable review boundary**

Add a pure schema-test Make target that does not read or regenerate the working migration ledger.

Run in the isolated worktree:

```bash
PYTHONDONTWRITEBYTECODE=1 timeout 60 \
  python3 scripts/test/family/test_locked_surface_migration_ledger.py

PYTHONDONTWRITEBYTECODE=1 timeout 120 \
  python3 scripts/test/family/test_locked_surface_occurrence_schema.py

PYTHONDONTWRITEBYTECODE=1 timeout 180 \
  make test-locked-surface-reconciliation-schema

git diff --check
git status --short --untracked-files=all
```

The new test suite must exercise CLI validation, Stage 0 audit, final audit and migration using temporary Git repositories and explicit scratch ledgers. Include deterministic migration and immutable legacy-authority loading.

Do not run the existing root generation target against the dirty ledger.

Freeze the implementation commit, complete diff, catalog, test fixtures, command results and hashes. Stop edits while fresh Astra review runs. Material changes after review require re-review.

Acceptance requires truthful v2 representation, rejection of coherent false evidence, preserved strict producer/source checks, no unresolved final opens, passing focused tests and a clear immutable Astra review.

Principal risks are schema downgrade, treating expectations as observations, self-enrolled authorities, empty/missing conflation, virtual-host ownership errors and false closure through unreferenced dependencies. This package must address those risks without accepting any rejected language census or claiming global Stage 0 completion.
