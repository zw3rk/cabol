# M‑V7A gate-rationalization review

**Verdict: PASS for a reduced M‑V7A architecture.** The M‑V6A rejection mixed real trust-boundary defects with checks that belong at narrower boundaries. M‑V7A can safely use a smaller high-signal suite. It does not need 148 named cases or 148 separate processes.

The rejected attempt-2 source confirms the dossier:

- `_profile` accepts caller-created `RouteProfile` values but compares only the template with the registry.
- standalone Unit validation checks only string shape; exact tokens are already checked by route binding;
- frozen outer dataclasses contain mutable dictionaries;
- `artifact_group_digest(..., sources=None)` permits an incomplete group commitment;
- `PurePosixPath` treats backslash as a valid POSIX filename character;
- the ACL test filters the tree to allowed paths before it compares the result.

The raw manager harness was not present in the repository or rejected worktree. Its hash and seven results remain recorded in the M‑V6A dossier. The candidate source was available and inspected directly.

## Gate classification

| M‑V6A finding | Classification | M‑V7A rule |
|---|---|---|
| Changed profile `availability` accepted | **Invariant enforceable at a narrower boundary** | Public APIs accept profile IDs only. Resolve every ID through the closed registry. Do not accept caller-created `RouteProfile` objects. |
| Changed profile `language_version` accepted | **Invariant enforceable at a narrower boundary** | Same ID-only rule. An independent exact-registry test still freezes every field, including version. |
| Standalone Unit with arbitrary token accepted | **Invariant enforceable at a narrower boundary** | Unit shape and route serialization are separate. Enforce exact tokens when the selected route binds a vector. Remove the standalone public validator, or treat it as shape-only. |
| Mutable `ValidatedPlan.cells` with stale digest | **Invariant enforceable at a narrower boundary** | The invariant is “no consumer can trust a stale digest,” not “all Python containers are recursively frozen.” Store immutable canonical bytes and derive the digest from them. Return decoded copies only. |
| Mutable `TrialIdentity.executed_input` with stale digest | **Invariant enforceable at a narrower boundary** | Use the same canonical snapshot rule. Trial creation accepts a validated vector snapshot, not an arbitrary vector dictionary. |
| Group digest accepts missing source facts/rendered argv | **Indispensable product invariant** | No public raw-dictionary group digest. Construct a complete normalized group authority during manifest validation. Its exact fields include ordered source facts and rendered compile argv. |
| Backslash path accepted | **Unnecessary/over-strict** | Paths are POSIX repository path strings. `/` is the separator; `\` is an ordinary filename character. Reject absolute paths, NUL, empty components, `.`/`..`, lexical non-normalization, and root escape. Do not add a Windows-path interpretation. |
| Tautological product ACL test | **Invariant enforceable at a narrower boundary** | ACL is a manager-owned worktree gate. Delete it from the product self-test. Measure the real diff and untracked/ignored delta from the recorded base. |

## Smallest sound M‑V7A architecture

Keep the same two-file ACL:

```text
scripts/test/family/sample_parity_schema.py
test/family/test_sample_parity_schema.py
```

Keep the exact eleven-profile registry from M‑V6A. Do not add `pascard.eval.v1`, Karda evidence, or a common-FC runtime selector.

Use these public boundaries:

```python
validate_manifest_v3_generic(manifest, root) -> ValidatedPlan
bind_route(profile_id, *, authorities...) -> tuple[str, ...]
require_executable(profile_id) -> RouteProfile
assert_current_repository_boundary(plan, expected_examples, expected_test_only, expected_absent)
derive_trial_identity(validated_vector, *, trial_id, executed_input) -> TrialIdentity
```

All profile parameters are strings. `RouteProfile` objects are registry results, never caller authorities.

`ValidatedPlan`, validated vector identities, and trial identities should store canonical JSON bytes. Their digest property hashes those bytes. A decoded view is a fresh copy and is never accepted where a validated snapshot is required. This avoids recursive freezing and stale cached hashes. If mutable normalized dictionaries are retained instead, every consumer must revalidate and recompute immediately before use, and no stored digest may be trusted. The canonical-byte snapshot is smaller and safer.

Normalized digest authorities are exact:

- group: ID, ordered complete source facts, compile profile ID and digest, rendered compile argv, complete outputs, fingerprint, cost policy, all Flat facts, determinism policy;
- vector: ID, group ID and digest, typed input, runtime profile ID and digest, rendered runtime argv, expected result, cost;
- trial: trial ID, validated vector digest, exact executed input;
- plan: schema identity, ordered cells/samples, invalid-case digests, group digests, vector digests.

There must be no optional source-fact or rendered-argv parameters. The runtime binder must run during vector validation. This is where exact Unit tokens and Arguments cardinality are enforced. A Unit trial needs no separate nullable `unit_identity`: the validated vector digest already commits to its group digest, source facts, route, rendered argv, and typed input.

Generic validation accepts planned profiles. `require_executable` rejects them. M‑V7A runs no process and promotes no cell.

## Reduced high-signal product suite

Replace the 148 individually executable cases with these 31 test functions. Use table-driven subtests for mutation families, with precise error paths.

1. `test_registry_exact_full_eleven_profile_table`
2. `test_profile_apis_accept_ids_only_and_reject_unknown_ids`
3. `test_planned_generic_and_current_executable_split`
4. `test_bind_all_eleven_routes_to_exact_argv`
5. `test_bind_rejects_missing_extra_and_unconsumed_authorities`
6. `test_bind_rejects_alias_escape_and_wrong_map`
7. `test_unit_tokens_are_enforced_by_selected_route`
8. `test_arguments_are_enforced_by_selected_route`
9. `test_posix_path_policy_accepts_literal_backslash`
10. `test_generic_accepts_empty_partial_and_one_example_plans`
11. `test_schema_and_nested_objects_have_exact_keys`
12. `test_logical_cell_identity_and_exact_current_boundary`
13. `test_source_facts_match_root_bytes`
14. `test_example_requires_exact_invalid_case`
15. `test_reconstructed_missing_invalid_case_fails_at_exact_path`
16. `test_invalid_diagnostic_authority_mutations`
17. `test_invalid_source_and_id_cannot_be_reused_or_alias_valid_source`
18. `test_group_source_and_output_origin_binding`
19. `test_vector_group_and_runtime_origin_binding`
20. `test_tagged_input_cost_flat_and_fingerprint_shapes`
21. `test_success_failure_and_fatal_outcome_shapes`
22. `test_group_vector_reference_closure`
23. `test_fc_file_authority_covers_all_languages_and_samples`
24. `test_native_inputs_are_outside_fc_equality`
25. `test_route_digest_matches_independent_canonical_spec`
26. `test_invalid_case_digest_is_exact_and_sensitive`
27. `test_group_digest_is_complete_and_sensitive`
28. `test_vector_digest_is_complete_and_sensitive`
29. `test_trial_digest_binds_validated_vector_and_executed_input`
30. `test_plan_digest_is_complete_ordered_and_snapshot_safe`
31. `test_four_v2_files_have_exact_blob_and_sha256_identity`

Tests 25–30 must independently compute expected canonical hashes. They must not merely call a generic product hash twice. Tests 27 and 28 must inspect the normalized authority and prove that ordered source facts and rendered argv are present.

One aggregate run is sufficient. Standard test selection can remain available for diagnosis, but M‑V7A PASS must not require 148 separate process launches. The old count rewarded ceremony and duplicated structural checks without increasing trust.

## Manager-owned gates

The manager, not the product self-test, must run:

- `python3 -m py_compile` on both files;
- the aggregate 31-test suite;
- an AST/import review for prohibited process, receipt, supervisor, environment-mode, generated-output, and live-evidence code;
- a real ACL comparison from recorded `BASE`, including tracked diff, untracked files, and changes to pre-existing ignored support files; generated `_build` and `__pycache__` output may be excluded explicitly;
- `git diff --check`;
- retained v2 gates;
- direct completeness;
- full diff review and a fresh cleared-context candidate review.

The frozen v2 identities remain:

```text
manifest  blob 1e8e55d5cc43b80f7d1f9c0ef4c5d9640ec2d551
          sha256 04af6ce1f88f27bc38b48b7f822ff3697fac335721acfec245b0785501e8190f
checker   blob c77c93134c503050374801f271ba530eabac6512
          sha256 4d24d6c83088d49ba357f7de6704d71051bf6e206047b1f524f7baa08f4bf713
wrapper   blob 678b89cd130c7d44b35a5f83eb80e07ebd0d806a
          sha256 2e93172e52d12015a1eca270381e631cf8d3dba9809c9f52a1ac53cefb5fa650
report    blob 155a6b0af8973e5092d1b0822c73f5bf64297440
          sha256 af92349e5e94ead06f3247cadcd589efba121d46c8cf089097ecb1751d36e95c
```

Current direct completeness was independently rechecked: exit 1, `required_cells=16`, `non_example_cells=16`, and `SAMPLE-PARITY-COMPLETENESS-RED`.

## Relaxed PASS/STOP

**PASS** requires the 31 tests, exact ID-only registry resolution, complete normalized digests, snapshot-safe plan/trial identities, exact route binding, planned/current separation, invalid-source authority, all-occurrence FC equality, exact v2 identity, retained v2 gates, 0/16 RED, real manager ACL, clean diff, and independent review PASS.

**STOP** on an invented profile; caller-supplied profile object; planned execution; manifest-controlled argv; route-level Unit or Arguments mismatch accepted; missing or aliased authority; incomplete group/vector digest; stale digest trusted after authority mutation; missing invalid case; FC equality limited to first samples; v2 drift; completeness other than 0/16 RED; process/live code; real out-of-ACL change; or non-PASS review.

Do **not** STOP because a shape-only Unit parser accepts non-route tokens, a decoded snapshot copy is mutable but cannot change its authority, a valid POSIX filename contains `\`, or a product self-test does not inspect Git state.

## Bounded clean-room Luna work order

Use one fresh worktree from a recorded accepted base. Authorize one ordinary Luna attempt, at most 2,400 seconds, plus one review-directed repair of at most 2,400 seconds only after manager gates pass and independent review finds a bounded defect.

Luna may read the M‑V7A work order, current v2 files, current parser routes, and accepted architecture records. It must not open or reuse rejected M‑V3 through M‑V6 product source. The work order supplies the counterexample shapes above.

Required sequence:

1. Write the reduced tests first.
2. Implement only the two authorized files.
3. Use ID-only route APIs and canonical authority snapshots.
4. Run the aggregate suite and `py_compile`.
5. Commit only after local green.
6. Report the commit, exact commands, exits, and changed paths.
7. Do not run processes from product code, migrate v2, promote cells, push, or claim live evidence.

This preserves the real trust boundary while removing the gates that made M‑V6A larger and more brittle than necessary.
