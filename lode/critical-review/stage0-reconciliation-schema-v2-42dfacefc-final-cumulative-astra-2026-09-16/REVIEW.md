**REJECT — the cumulative tranche still admits a cyclic graph at Stage 0, accepts noncanonical runtime indexes at final audit, and has a dependent malformed-value exception path.**

Reviewed immutable clean candidate `42dfacefc5335a1580f64179d63eeb4e102578ac` in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, against base `6a7a180681c753c20078cd24215f36893d1d6674`. The complete range contains **61 commits** and changes exactly the authorized schema and test files. This review concerns the cumulative tranche, not just the last proof-reference correction. It does not authorize integration.

The active `GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`, original schema design, frozen constructor work order, preserved cumulative rejections, subsequent correction acceptances, and exact 42d full-gate receipt establish the review boundary. The user's current direction is canonical unreleased schema only: fixes must reject unsupported live aliases and malformed values, not add compatibility normalization.

1. **P1 — the admitted `argument_roles` alias drops ordinary edges from the namespaced product graph.**

   [Authority validation at line 1557](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1557) accepts `argument_roles` when `arguments` is absent. However, [the namespaced graph at line 1702](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1702) reads only `arguments`. Its missing-field default silently discards all ordinary input edges under the alternate spelling.

   Start from the retained source-backed `namespaced_ordinary_cycle_fixture()`, which has `A.plan → B.plan → A.plan`. In each authority make only this occurrence-inventory change, then refresh its semantic digest:

   ```python
   for occurrence in authority["occurrences"]:
       occurrence["argument_roles"] = occurrence.pop("arguments")
   ```

   Complete-context `validate_authority` returns exactly `[]` for both starting authorities. With canonical `arguments`, both return `namespaced product provenance contains a cycle`.

   Independent public enrollment uses the exact same cyclic source and declarations, plus a source-rewritten DAG control from `faithful_dag_variant`. Each of the four variants has a separate Git census, complete two-authority catalog, coherent hashes and independently derived expected document. Execution is explicitly unobserved with its owned open execution dependency; this tests honest Stage 0 admission without inventing a successful execution of cyclic modules.

   | Variant | Authority, catalog loader, document validation, Stage 0 schema audit | Stage 0 CLI | Final schema audit and CLI |
   |---|---|---|---|
   | Canonical cycle | Specific cycle diagnostic | Integer 1 | Rejected |
   | Same cycle using `argument_roles` | **All exactly `[]`** | **Integer 0, empty stderr** | Rejected only for unobserved/open execution; cycle diagnostic is absent |
   | Canonical source-rewritten DAG | All exactly `[]` | Integer 0 | Expected unobserved/open rejection |
   | Same DAG using `argument_roles` | All exactly `[]` | Integer 0 | Expected unobserved/open rejection |

   This is a demonstrated graph-admission bypass on five public routes. It is **not** a demonstrated final closure of the cyclic program: the honest open execution records still block final closure. The bypass nevertheless violates the retained requirement to reject complete local/ordinary/constructor/qualified cycles at authority admission. It also repeats the class of inconsistent registry interpretation addressed by the earlier `typed_products` correction.

   **Required fix:** make `arguments` the sole admitted v2 occurrence inventory. Reject the presence of `argument_roles`, including equal duplicate, null and malformed values. Preserve ordinary edges, every produced output, constructor edges, declared dependencies, qualified identities and null-local qualifier behavior. Do not repair this by adding another alias fallback to the graph. Review the remaining live v2 alternate-field paths under the user's canonical-only direction; this report does not accept them merely because earlier code admitted them. Keep any separately authorized immutable historical reader distinct from live v2 admission.

   Add paired canonical cycle/DAG and alternate-spelling cycle/DAG controls through all seven routes. Use an honest unobserved Stage 0 pair and retain observed valid DAG controls. Require the intended cycle or unsupported-spelling diagnostic, exact successful controls and independent CLI assertions. Keep receipt/input checks active; their unrelated failure must not substitute for graph rejection.

2. **P2 — runtime argument indexes use Python's coercive equality instead of the canonical integer contract.**

   [Runtime vector comparison at line 889](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:889) compares the submitted list of dictionaries with the derived expected list. It does not validate the submitted indexes with `_integer`. In Python, `False == 0`, `True == 1`, `0.0 == 0` and `1.0 == 1`.

   Starting independently from `runtime_authority_fixture()`, change the runtime receipt's first argument index from `0` to `false` or `0.0`, or its second argument index from `1` to `true` or `1.0`. Refresh the canonical receipt payload bytes, content hash, semantic registry digest and temporary enrollment pins. No source, product, artifact, type, namespace, producer, argument order or observed verdict changes.

   **Each of the four malformed variants returns exactly zero errors through all five API routes and integer status 0 with empty stderr through both CLIs, including final audit: 28 false accepts.** The unchanged integer control passes all seven routes. List/object index controls receive `runtime argument vector is not trusted` through the five outcome-validation routes; authority validation and the loader alone do not check those vector indexes.

   This is a structural qualification failure in separately enrolled receipt data, not proof that a submitted ledger can replace the production trust root. Canonical JSON serialization preserves `false` versus `0`; resealing the bytes does not justify accepting those distinct JSON types as the same position.

   **Required fix:** validate each runtime argument record and its positional index as an integer excluding Boolean values before exact vector comparison. Reject floats and malformed containers without coercion. Preserve ordered namespace/kind/ref/type/hash identity and the zero/multiple-input cases. Add permanent paired tests for integer, Boolean, float, null, missing, list and object indexes at both retained positions, with explicit final API/CLI checks and standalone outcome coverage. Removing the index-type predicate must make the intended malformed-type assertions fail while integer controls stay successful.

3. **P2 — a malformed dependency subject reaches an unguarded lookup after earlier structural rejection.**

   [_validate_dependency_closures at line 1805](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1805) executes:

   ```python
   _records(authority, "occurrences").get(dependency.get("subject"))
   ```

   It assumes the dependency's subject is a string even when `_validate_dependency_bindings` has already reported an invalid binding. A coherent dependent-row mutation reaches this lookup: set the enrolled dependency's `subject` to `[]` or `{}`, and set the corresponding submitted outcome stage and dependency closure subjects to the same value. Preserve its string `stage_id`, row, phase, domain and valid receipt references, and refresh the authority digest/enrollment.

   Both malformed cases produce structured authority and catalog-loader errors, including `dependency execution-parse has an empty or malformed binding`. However, document validation, both schema document audits and both CLIs raise `TypeError: unhashable type: 'list'/'dict'`: **10 exceptions across five routes**. Captured CLI statuses are null because no ordinary integer return occurs. Those are failures, not valid nonzero refusals.

   The valid string-subject control passes exactly through all seven routes. An unknown-string subject produces ordinary structured errors and integer status 1. All cases use the actual public enrollment at the CABOL-owned OCaml path `src/cabol.ml`; every scratch ledger is unchanged.

   **Required fix:** admit only a nonempty string dependency subject before resolving its occurrence in the closure traversal. Preserve the existing binding diagnostic and continue independent closure/outcome checks where safe. Do not stringify containers, catch all exceptions, or skip complete validation after the earlier authority error. Add this dependent authority-plus-row shape matrix to the permanent public tests, including a later unrelated invalid fact to prove diagnostics continue. A single-field authority-only mutation does not reach this seam and is insufficient coverage.

Verification and retained obligations:

- The complete **2,103-line schema validator**, cumulative production diff, 61-commit sequence, relevant checker/catalog/document routes, affected runtime/graph/public-enrollment helpers, and retained constructor/source/argument tests were inspected. The **48** preserved schema review/receipt documents were inventoried with SHA-256; direct review covered the governing design/work order and relevant cumulative/correction reports. A fresh line-by-line reading of every historical report and every line of the 7,315-line test file was not completed after the three decisive counterexamples. This rejection does not accept the unaudited remainder.
- The latest classification-reference, virtual-origin, sidecar-identifier, products-only and runtime-proof-reference corrections remain present. The focused checks below retain exact empty content, mandatory spans, materialized source/virtual-host inputs, classification closure, qualified/local runtime proof references, mixed graphs, constructor controls, source/product argument distinctions, fixed-catalog substitution rejection and conservative migration. Their success does not discharge the new findings.
- AST inventory is **74 → 101 distinct test methods**, with no removed or duplicate method names. Eleven retained focused methods pass. No new full gate was run. No new guard-removal sensitivity acceptance is claimed; that is required after the corrections.
- The official 42d gate receipt matches the current schema/test/checker hashes and records **48 legacy tests plus 101 schema tests passing**, schema time **117.444 seconds**, under the controller's fixed 180-second outer limit. This review does not supersede that successful command result; the new counterexamples show missing qualification coverage.
- Constructor/language semantics remain owned by their accepted source-aware package. Graph sources and metadata here prove the schema's graph behavior, not successful execution of cyclic OCaml modules or a language compiler. The synthetic base authority used for the closure probe establishes shape handling only. Pinned real-source, migration-conflict and permanent original-matrix obligations identified in the frozen work order remain separate. No Stage 0 or language census completion is claimed.

Exact bounded commands ran from the candidate root. Evidence directory:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-42d-cumulative-hpa4wue9
```

```text
python3 -B <evidence>/shape-sweep.py
  subprocess timeout 35s; collector exit 0; 8,784 calls; zero exceptions; 2.688s.
python3 -B <evidence>/public-probes.py
  subprocess timeout 45s; collector exit 0; 15 cases; 105 route results; 12.489s.
```

The single-field sweep independently replaces each runtime-authority path with 12 null/scalar/container values and invokes authority validation plus final reconciliation. Its zero-exception result does not imply semantic acceptance: it records exceptions only, and does not generate the dependent malformed closure subjects. The public collector records all results, including false accepts and exceptions. Collector exit 0 means collection completed.

The public collector uses the real catalog loaders and production validators. It recomputes `checker.expected_document(repo)` at every document-validation entry, including both CLIs: **45 fresh calls**. Only fixture catalog pins and a wrapper supplying that real independently derived expected document change in memory. The graph fixture helper is adapted only to preserve its existing exact receipts and represent execution as unobserved; production graph/validation decisions are unchanged. All **15 scratch-ledger byte comparisons pass**. Both starting authorities are checked in the graph authority/loader routes.

The focused command was one argument vector under `subprocess.run(..., timeout=55)`:

```text
python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py
  OccurrenceSchemaV2Test.test_empty_content_is_exact_and_distinct_from_missing
  OccurrenceSchemaV2Test.test_mandatory_expression_and_argument_spans_reject_null_and_bad_shapes
  OccurrenceSchemaV2Test.test_observed_virtual_host_receipt_binds_exact_input_bytes
  OccurrenceSchemaV2Test.test_multi_source_observation_binds_every_source_content
  OccurrenceSchemaV2Test.test_classification_dependency_closure_is_limited_to_non_invocation
  OccurrenceSchemaV2Test.test_runtime_proof_references_guard_qualified_and_local_outcomes
  OccurrenceSchemaV2Test.test_mixed_constructor_cycle_qualifiers_are_closed_on_all_routes
  OccurrenceSchemaV2Test.test_constructor_proof_valid_controls
  OccurrenceSchemaV2Test.test_multi_argument_source_and_product_resolutions_remain_distinct
  OccurrenceSchemaV2Test.test_fixed_catalog_rejects_constructor_substitution
  OccurrenceSchemaV2Test.test_migration_is_deterministic_and_preserves_legacy_record
```

**Exit 0; 11 tests passed in 14.270 seconds**, process time 14.424 seconds. Exact argv, logs, probes, graph/closure inputs, structured results, history, cumulative production diff, integrity records and evidence hashes are retained in the directory above.

Integrity checks pass: base ancestry, exact two-file ACL, cumulative and working-tree `git diff --check`, unchanged HEAD/tree and clean candidate status. Candidate tree is `99eb410cfde31d188e7831bd968f34244cde62ac`.

```text
schema SHA-256:
ee34c5a87d65ead298f774a7fadaa1881dc54bdb82b3958d85aa7fa604a46c57
tests SHA-256:
4cff0631bfcda115f7a2e2d663578ecf25ae257224b62388d259aba0b6cdf1cc
checker SHA-256:
b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger SHA-256:
e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
protected controller ledger SHA-256, unchanged:
8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

The controller ledger was already modified before this review and was hashed only. Only this requested report is written and committed in the controller repository. No candidate edit, integration, full/heavy gate, push, deployment or stage advancement occurred. Keep the tranche unapproved, fix the three findings with paired sensitive regressions, obtain fresh correction review and the official full gate, then resume final cumulative review.
