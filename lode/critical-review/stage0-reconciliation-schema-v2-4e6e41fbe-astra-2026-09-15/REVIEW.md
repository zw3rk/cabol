REJECT

Independent immutable Astra acceptance review of shared Stage 0 reconciliation schema v2, 2026-09-15.

Candidate: `4e6e41fbe84ab244949efb8f2a5d6889fb54d110` in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`.
Base: `62c5ae19f9863b4fae6cfba67aece75ca65205fa`.
Authority: `lode/critical-review/stage0-reconciliation-schema-v2-design-astra-2026-09-15/REVIEW.md`, including §§9–10. The active locked five-language goal, applicable project rules, accepted checker review and Karda R8 review were read. The thread goal tool returns no separate active goal object. This review does not accept a language census or authorize integration.

The candidate changes exactly the seven authorized files. All seven working files match the frozen commit and their before/after SHA-256 values. Candidate status is clean. The controller retains only its pre-existing modified migration ledger. No candidate/repository file was changed, no writer was contacted, and no root ledger-generation target ran.

The official tests pass, but independent probes demonstrate material acceptance failures and valid cases that the schema cannot represent. Reject this commit; a corrected immutable commit needs fresh review.

Material findings

1. **Source-content errors are discarded at authority validation.** `locked_surface_occurrence_schema.py:609` calls `decode_content` without adding its errors. An authority with a required source whose `data` is omitted, null, inconsistent with the declared hash/count, a negative/boolean count, or an unresolved `content_ref` is accepted. The content helper itself correctly rejects these cases; the public authority path loses the result. `source-*` probes recompute the semantic registry digest. A separate temporary Git/catalog fixture proves that `_load_catalog_authority` and full `--audit` both return success with missing source content. This violates the central empty-versus-missing and exact-source requirement.

2. **Virtual hosts bypass the owning pinned physical row.** `audit_reconciliation` checks the row path/hash/count only when an occurrence directly references a physical host (`locked_surface_occurrence_schema.py:770`). A virtual copy pointing to a physical host at `untracked/foreign.ml` passes the full CLI final audit, although that path is absent from the fixture's pinned Git tree and the occurrence belongs to `src/karda/review_client.ml`. All source/host/catalog hashes and the copy derivation are coherent. Catalog loading calls `validate_authority` without the optional independently derived `source_bytes`/`expected_row_ids` arguments (`check_locked_surface_migration_ledger.py:880`). Follow each virtual origin to its owning physical host and enforce the actual census path/blob there. A direct physical-host byte substitution is correctly rejected; the bypass is the virtual edge.

3. **Product cycles and construction evidence are incomplete.** The v2 product graph contains only manually supplied `product.dependencies` (`locked_surface_occurrence_schema.py:623`); it does not derive edges from a producer occurrence's typed arguments. Product `p`, produced by `call`, can also be an input to `call` and pass validation. The old checker derives producer/input edges and rejects such cycles. The new positive multi-argument test at `test_locked_surface_occurrence_schema.py:321` actually blesses this self-consumption. Also, any truthy `direct_construction`, including `{"invented":true}`, qualifies as a proof at line 628. Declared projection mismatches and missing producer IDs are rejected, but a matching projection declaration has no required source/proof link. Keep accepted sidecar semantics as the authority; still require exact admitted proof references and derive the complete structural producer graph. An arbitrary matching declaration is not evidence that this checker independently verifies an OCaml field.

4. **Argument resolutions and namespace qualifiers are not closed.** The argument loop validates local source/product membership, but `open`, `host` and `external` branches have no equivalent dependency, host or contract check (`locked_surface_occurrence_schema.py:697`). Stage 0 accepts an open argument with an absent dependency and a host argument with an absent host. Final audit also accepts those unresolved arguments when an otherwise admitted receipt uses `input_ref`; these cases have no row opens. An external argument needs no enrolled contract. A resolution carrying `authority_id: foreign-authority` silently resolves its local `source_ref` instead of validating the qualifier. The same qualifier is ignored on an observation dependency. Separate authority registries can coexist, but explicit cross-authority identity/type checking is absent. Reject unsupported qualifiers instead of silently reinterpreting them. Foreign sink language is likewise not checked against occurrence/catalog language. The exploratory empty-argument probe is not, by itself, a claim that every zero-argument call must be rejected; exact AST arity remains the language authority's responsibility.

5. **Expectation and runtime evidence can be absent.** A specified predicate without `source_ref` passes with `evidence_refs: []` or `evidence_refs: ["does-not-exist"]`; line 349 checks only whether the field is a list, never that it is nonempty and resolved. Runtime-rejection evidence accepts `artifact_ref: "missing-artifact"` plus any nonempty runtime-vector object because line 184 checks only string/object shape. No artifact/product membership or artifact bytes are resolved. These probes pass with coherently regenerated receipt bytes and semantic registry hashes. The runtime case passes for both supported-positive and supported-negative row dispositions; v2 omits the existing runtime-negative/supported-positive rule. An opaque accepted receipt is allowed, but a dangling artifact reference is not an exact evidence link.

6. **Final closure remains bypassable.** The v1 final guard rejects only `status: positive` (`check_locked_surface_migration_ledger.py:628`). Correctly shaped `source-negative`, `diagnostic-negative` and `runtime-negative` records pass final reconciliation with only a phase and free-text assertion, without observed diagnostics or execution evidence. Runtime-negative passes with the required supported-positive disposition. This is specifically forbidden by work-order §8. Separately, a fully shaped authority dependency with `closure: open`, an actual row/subject/stage and an unrelated unresolved source-analysis work package passes final v2 audit if no observation selects it and the row's `open_dependencies` is empty. The new row-level unused-open guard works, but does not close authority-owned obligations or open argument resolutions. Preserve v1 structural reading at Stage 0; do not qualify ambiguous legacy labels at final. A historical execution dependency can be superseded only by an explicit verified closure mapping; it must not erase an unrelated open obligation.

7. **Multiple occurrences and verified non-invocations cannot be represented faithfully.** At lines 775–781 the same row-level `outcomes` object is validated separately against every occurrence's exact required-stage set and subject. Two valid calls on one physical row, with distinct stage IDs/predicates, have a valid authority but their union is rejected. Splitting the same row/authority into two reconciliations is also prohibited by the controller's exact-one mapping. Both fixture calls consume real empty source values, so this also exposes the required two-empty-occurrence gap. Outcomes need an occurrence-keyed structure or an unambiguous per-consumer association. A proved non-invocation with `not-applicable` expectation/observation is impossible: line 341 permits that expectation, but line 290 rejects the corresponding predicate verdict. Independent one-occurrence parse-success/check-refusal, unknown, static refusal and host-compile-domain controls pass.

8. **Migration modifies input aliases and admits mixed schemas.** `migrate_locked_surface_reconciliation.py:40` writes the output without checking identity with the input. Same pathname, hard link and symlink output aliases all return 0 and overwrite the original input bytes. Normal distinct-path migration is deterministic and preserves the original JSON/hash. The conflict check only handles three top-level keys on already-v2 input: a v1 record containing conflicting v2 `outcomes`, and a v2 record retaining nested legacy consumer outcomes both return success. The migrator itself emits retained legacy `consumers[].outcome` alongside v2 facts rather than confining them to the immutable legacy record. Either define an explicit migration-envelope schema with no competing live facts, or reject mixed live versions. The existing conservative unknown/unobserved conversion is honest; it must not be weakened while fixing preservation and conflict checks.

Trust-boundary assessment

The pinned catalog mechanism works for ordinary submissions: omitted catalog, altered catalog under the existing pin, authority-byte substitution, omitted required reconciliation, omitted schema, v2-to-v1 downgrade, foreign authority ID, missing required stages and forged observation references fail through actual CLI validation. A candidate cannot enroll a new authority by recomputing its own ledger metadata. No production catalog pin was changed during review.

Temporary-Git tests independently create a host commit, preflight, controller catalog and authority. The test harness changes only the in-memory catalog SHA-256 constant to admit that separately controlled fixture trust root; no validator, loader, expected-document or audit function is mocked. The root remains fixed for catalog/authority substitution attacks. Separate coherent malformed-authority fixtures test structural validation at enrollment and subsequent CLI use. These do not claim an untrusted ledger can replace the production pin. Language-sidecar semantic truth still needs separate acceptance; this shared package must reject malformed content, dangling links, wrong Git ownership and provenance cycles even after receiving an enrolled authority.

All semantic registries are included in the v2 registry digest. Mutation scripts use an independent canonical JSON/hash implementation. Changed receipt metadata is serialized back into receipt bytes and rehashed. Own results include negative controls and source-backed valid alternatives; the review does not treat all changes to an accepted authority as necessarily false.

The original three trust-hole shapes—ID-only dependencies, unregistered projections and unproved arbitrary virtual transforms—now fail. Their stronger variants expose the failures above. Missing/duplicate sink IDs, missing hosts/products/producers, unknown explicit product dependencies, declared projection mismatch, changed pinned physical bytes and conflicting occurrence ID aliases fail. The fixture suite accepts ordinary static success, static refusal, unknown expectations with owned dependencies, observed final success, mixed-stage observations, five namespaces on a controller-owned shared row, and exact direct/ref/assembly empty content. All CLI read-only checks retain their input ledger hashes.

Legacy boundary

The legacy CardaLog authority is preserved byte-for-byte from base to candidate, SHA-256 `1f4a74ca12a5c1d8a62bf087df372aa8180fbf8a5108711938c1b85c96baf796`. Catalog identity and census/source-report pins are preserved. The base loader and candidate loader return the identical ordered list of 186 errors. This is evidence of preserved rejection, not accepted CardaLog semantic content.

All 47 legacy test names remain. Forty-six test ASTs are unchanged; `test_authority_loader_uses_repo_and_checks_canonical_registry` adds controlled catalog setup/pinning without weakening its assertions. One new unused-row-open test brings the suite to 48. Final positive-v1 tightening is intentional, but corresponding negative-v1 tightening is missing. The new Make target runs both focused suites without reading or generating the working ledger.

Work-order §§9–10 matrix

| Required fixture area | Candidate tests and independent result |
|---|---|
| Static success/refusal, both unobserved | Success tested by candidate; independent refusal control passes. |
| Unknown with exact owned obligation | Covered; valid control passes, final unknown rejects. |
| Missing expectation/observation evidence, forged refs | Observation references reject; missing or nonexistent predicate evidence passes. |
| Runtime rejection remains positive with artifact/vector proof | Required positive/negative pair absent from candidate suite; independent dangling artifact and negative disposition pass. |
| Observed parse success / unobserved checker refusal | Candidate fixture has two success stages; independent mixed-verdict control passes for one occurrence. |
| Installed split success / later host compilation refusal | No actual installed-client sequence fixture in candidate suite; independent host-domain refusal shape passes. Virtual physical ownership fails. |
| Swallowed assert_failure remains unconstrained | No source-backed swallowed-handler fixture; generic unknown is representable. Shared tests need the accepted source-derived predicate, not a name heuristic. |
| Empty direct/component/result, absent/null/length/hash distinctions | Direct helper tested; independent empty legacy assembly passes and malformed components reject. Authority source content bypasses all helper failures. |
| Two empty inputs with distinct occurrences | Missing candidate paired case; independent two-occurrence authority passes but reconciliation rejects. |
| All five physical namespaces and mixed shared row | Covered and independently passes; wrong shared-row owner rejects. Qualified cross-authority references remain unresolved/ignored. |
| Generated hosts and valid/invalid origins | Local copy/cycle/proof metadata tested; full CLI accepts untracked physical origin. |
| Missing/foreign/duplicate sinks | Missing/duplicate IDs reject; foreign sink language passes. |
| Projections, valid chains, producers and cycles | Partial tests; cycle negative leaves stale registry digest, while multi-argument positive blesses self-cycle. Independent recomputed self-cycle passes. |
| Multiple source/product arguments | Kinds remain distinct; producer graph and non-source/non-product branches incomplete. |
| Authority deletion, extra mappings, namespace collisions | Catalog removal, wrong authority and exact mapping failures exercised. Five independent local namespaces work; explicit cross-authority qualifiers not validated. |
| Catalog substitution, schema downgrade, aliases | CLI attacks reject; conflicting occurrence local_id/id rejects. Broader unsupported aliases are not a substitute for namespace validation. |
| Every final open, unobserved outcome | Unobserved and unused row open reject; unused authority open, open argument and legacy negative labels pass. |
| Truthful correction then verified observation | Independent static/unknown and verified-final controls pass for a single occurrence. |
| CLI/preflight/expected-document/stage0/final/migration | Actual temporary Git fixtures exercised; no working ledger regeneration. Migration is deterministic only with distinct paths and does not enforce input identity/conflicts. |

Commands and outcomes

Executed in the frozen candidate worktree with `PYTHONDONTWRITEBYTECODE=1`; test scratch directories were redirected under this review directory:

```sh
timeout 60 python3 scripts/test/family/test_locked_surface_migration_ledger.py
# exit 0; 48 tests passed

timeout 120 python3 scripts/test/family/test_locked_surface_occurrence_schema.py
# exit 0; 25 tests passed

timeout 180 make test-locked-surface-reconciliation-schema
# exit 0; 48 legacy and 25 schema tests passed

git diff --check 62c5ae19f 4e6e41fbe84ab244949efb8f2a5d6889fb54d110
# exit 0

git diff --check
# exit 0

git status --short --untracked-files=all
# exit 0; empty
```

Independent commands, each with `PYTHONDONTWRITEBYTECODE=1`, from any directory:

```sh
timeout 60 python3 /tmp/shared-schema-v2-acceptance-4hy7lm4j/probe_schema.py
timeout 60 python3 /tmp/shared-schema-v2-acceptance-4hy7lm4j/probe_extra.py
timeout 60 python3 /tmp/shared-schema-v2-acceptance-4hy7lm4j/probe_cli.py
timeout 60 python3 /tmp/shared-schema-v2-acceptance-4hy7lm4j/verify_boundary.py
```

All exited 0 as evidence collectors, not as acceptance assertions. They retain 27 structural/outcome probes, 47 additional migration/provenance/positive probes and 18 catalog/CLI probes. Each external migration invocation is additionally bounded at 20 seconds; Git operations are bounded at 10–20 seconds. Temporary Git replays emit only harmless re-init warnings. The initial legacy negative probe used invalid legacy phase `parse` and rejected; corrected `check`/`compile`/`runtime` probes establish the actual final-closure failure. This correction is preserved rather than hiding the first probe.

No compiler/Lean/frontend build was needed for this shared structural-schema acceptance boundary. Installed-client and real-language source semantics require the missing sidecar-backed matrix fixtures; they were not inferred from names or old language reports. No complete migrated ledger was accepted or regenerated.

Frozen seven-file hashes

| File | SHA-256 |
|---|---|
| `Makefile` | `a1c6f0ed0029e1b4fd87ea4f40c1cfc0cf713d8231d335e24a6e1439d00d3a59` |
| `lode/language-family/locked-surface-migration-2026-09-14/occurrence-authorities.json` | `62132f377b6a7bacde02e26d61d2e1cceeee1b37b6ee073b3efe7ef3df188c04` |
| `scripts/test/family/check_locked_surface_migration_ledger.py` | `02202996fbcc8376810e7d42e41740fcbcbbb110da3f9cc581c638674f795e99` |
| `scripts/test/family/locked_surface_occurrence_schema.py` | `39944b1cd1566d63c4eb167d063a69ad1deccca5aabaa08ee2c968e75133126a` |
| `scripts/test/family/migrate_locked_surface_reconciliation.py` | `41bc56bb96d0e0269f7b6129c7f6cdc8dab4ea5ce8621827bb61a89e8cde9439` |
| `scripts/test/family/test_locked_surface_migration_ledger.py` | `fb60dda0f7e034131ce8727e433c89da8553ae3246919d0584d09385cd99f2af` |
| `scripts/test/family/test_locked_surface_occurrence_schema.py` | `c21fb08776dfb14a947c899898e438bc8bff04f7651e3588688a3b1573499a4d` |

Evidence files

- `complete.diff`, `frozen/`, `candidate-hashes-before.json`, `candidate-hashes-after.json`, `state-before.json`, `boundary-results.json`: immutable boundary and complete ACL diff.
- `official-results.json`, `run_official.py`: exact official commands, output and exits.
- `probe_schema.py`, `schema-probes.json`, `schema-probes.log`: independently constructed schema fixtures and original trust-hole mutations.
- `probe_extra.py`, `extra-probes.json`, `extra-probes.log`: migration aliases/conflicts, corrected v1 tests, graph/link mutations and valid alternatives.
- `probe_cli.py`, `cli-probes.json`, `cli-probes.log`: actual CLI/preflight/catalog checks, immutable-input hashes and full error output.
- `cli-fixture/`, `invalid-content-enrollment/`, `foreign-virtual-origin/`: independently committed physical source roots and exact admitted/mutated fixture bytes.
- `migration-*/`: actual CLI migration inputs, aliased outputs and normal deterministic outputs.
- `verify_boundary.py`, `base-checker.py`, `legacy-loader-errors.json`: exact old/new authority-loader comparison and test-body compatibility checks.

Probe result index

The intended result column records the adversarial/positive intent of each probe; findings above distinguish definite structural failures from exploratory semantic-limit probes. Evidence collector exit 0 is not validator success. `accepted` means the invoked validation returned no errors, or the CLI returned 0.

| Set | Probe | Intended | Actual |
|---|---|---|---|
| schema | `valid-source-backed-empty-authority` | accept | accept |
| schema | `valid-static-unobserved` | accept | accept |
| schema | `valid-observed-final-control` | accept | accept |
| schema | `final-unobserved-control` | reject | reject |
| schema | `prior-id-only-dependencies` | reject | reject |
| schema | `prior-unregistered-projection` | reject | reject |
| schema | `prior-unproved-virtual-transform` | reject | reject |
| schema | `source-missing-content` | reject | accept |
| schema | `source-null-content` | reject | accept |
| schema | `source-hash-byte-mismatch` | reject | accept |
| schema | `source-negative-count` | reject | accept |
| schema | `source-boolean-count` | reject | accept |
| schema | `source-missing-reference` | reject | accept |
| schema | `unproved-direct-product` | reject | accept |
| schema | `producer-consumes-own-product` | reject | accept |
| schema | `open-argument-unowned` | reject | accept |
| schema | `external-argument-uncontracted` | reject | accept |
| schema | `foreign-sink-language` | reject | accept |
| schema | `missing-sink-control` | reject | reject |
| schema | `missing-host-control` | reject | reject |
| schema | `missing-producer-control` | reject | reject |
| schema | `predicate-empty-evidence` | reject | accept |
| schema | `v1-unobserved-negative-final` | reject | reject |
| schema | `valid-two-call-authority` | accept | accept |
| schema | `two-call-reconciliation-union` | accept | reject |
| schema | `verified-non-invocation` | accept | reject |
| schema | `runtime-missing-artifact-negative-disposition` | reject | accept |
| extra | `legacy-unobserved-negative-final-correct-phase` | reject | accept |
| extra | `legacy-final-source-negative` | reject | accept |
| extra | `legacy-final-diagnostic-negative` | reject | accept |
| extra | `legacy-final-runtime-negative` | reject | accept |
| extra | `migration-normal` | accept | accept |
| extra | `migration-deterministic-control` | accept | accept |
| extra | `migration-honest-unobserved-control` | accept | accept |
| extra | `migration-same-path` | reject | accept |
| extra | `migration-hardlink` | reject | accept |
| extra | `migration-symlink` | reject | accept |
| extra | `migration-mixed-v1-has-v2-outcomes` | reject | accept |
| extra | `migration-mixed-v2-nested-legacy-outcomes` | reject | accept |
| extra | `migration-mixed-v2-top-legacy-outcome` | reject | reject |
| extra | `valid-static-refusal-control` | accept | accept |
| extra | `valid-unknown-control` | accept | accept |
| extra | `final-unknown-rejected` | reject | reject |
| extra | `predicate-nonexistent-evidence` | reject | accept |
| extra | `cross-authority-source-ref-ignored` | reject | accept |
| extra | `argument-unknown-host` | reject | accept |
| extra | `omitted-arguments-authority` | reject | accept |
| extra | `omitted-occurrence-stage-disagrees-with-global` | reject | reject |
| extra | `omitted-global-stages-control` | reject | reject |
| extra | `product-unknown-dependency-control` | reject | reject |
| extra | `projection-matching-unproved-declaration` | reject | accept |
| extra | `projection-mismatched-declaration-control` | reject | reject |
| extra | `direct-source-proof-control` | accept | accept |
| extra | `unused-authority-open-at-final` | reject | accept |
| extra | `valid-five-authority-shared-control` | accept | accept |
| extra | `shared-controller-owner-mutation` | reject | reject |
| extra | `empty-content-helper-control` | accept | accept |
| extra | `empty-via-trusted-reference-control` | accept | accept |
| extra | `missing-content-helper-control` | reject | reject |
| extra | `final-open-argument-proof-gap` | reject | accept |
| extra | `final-host-argument-proof-gap` | reject | accept |
| extra | `final-external-argument-proof-gap` | reject | accept |
| extra | `runtime-missing-artifact-positive-disposition` | reject | accept |
| extra | `valid-empty-assembly-control` | accept | accept |
| extra | `missing-empty-assembly-content` | reject | reject |
| extra | `null-empty-assembly-content` | reject | reject |
| extra | `boolean-empty-assembly-result` | reject | reject |
| extra | `valid-observed-parse-unobserved-check-refusal` | accept | accept |
| extra | `foreign-qualified-dependency-ignored` | reject | accept |
| extra | `coherent-physical-host-byte-substitution` | reject | reject |
| extra | `duplicate-sink-control` | reject | reject |
| extra | `missing-product-control` | reject | reject |
| extra | `conflicting-occurrence-alias-control` | reject | reject |
| extra | `valid-host-compile-refusal-domain-control` | accept | accept |
| CLI | `valid-expected-document` | accept | accept |
| CLI | `valid-stage0-cli` | accept | accept |
| CLI | `valid-final-cli` | accept | accept |
| CLI | `omit-reconciliation` | reject | reject |
| CLI | `downgrade-schema` | reject | reject |
| CLI | `omit-schema` | reject | reject |
| CLI | `omit-required-stage` | reject | reject |
| CLI | `foreign-authority-reference` | reject | reject |
| CLI | `foreign-row-path` | reject | reject |
| CLI | `fabricated-observation-reference` | reject | reject |
| CLI | `unused-final-open` | reject | reject |
| CLI | `missing-catalog` | reject | reject |
| CLI | `candidate-recomputed-catalog-substitution` | reject | reject |
| CLI | `authority-substitution-under-fixed-catalog` | reject | reject |
| CLI | `enrolled-authority-missing-source-content` | reject | accept |
| CLI | `cli-missing-source-content` | reject | accept |
| CLI | `cli-untracked-virtual-physical-origin` | reject | accept |
| CLI | `real-legacy-authority-preserves-refusal` | reject | reject |

Integration risk is high: these defects can turn absent source bytes, unresolved provenance or unexecuted negative expectations into final closure while rejecting ordinary multi-call rows. Keep the current candidate unintegrated. Retain strict trust-root pinning and all passing controls while fixing the eight finding groups. Any implementation or catalog change requires a new immutable review.
