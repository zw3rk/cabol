**ACCEPT — the bounded runtime constructor proof-reference correction closes the reported P2 exception and coercion path.**

Reviewed immutable candidate `42dfacefc5335a1580f64179d63eeb4e102578ac` in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`, against base `3c3322ffebe615a4c706db1c902b5c3938a4a643`. The range contains the red regression commit `808ce63279f0cbcf89f7e9c1992d5ec86e7d09c1` and the correction commit. It changes exactly the authorized files:

- `scripts/test/family/locked_surface_occurrence_schema.py`
- `scripts/test/family/test_locked_surface_occurrence_schema.py`

There are **no blocking findings and no required code fixes within this bounded correction**. This accepts the correction to the final cumulative review's reported finding. It does not accept the full cumulative tranche or authorize its integration. The official full gate and resumed final cumulative review remain required.

Review findings and evidence:

1. **Reported P2: resolved.** At schema lines 869–879, the runtime vector traversal initializes the proof to `None`, requires a nonempty string `proof_ref`, and only then performs either the qualified lookup or the local fallback. Malformed references produce an ordinary diagnostic. The removed `str(proof_ref)` conversion can no longer turn malformed JSON into an enrolled proof identity. Lists and objects cannot reach the local dictionary key lookup. There is no broad exception handler or new early return. Unknown strings still fail to supply the trusted proof hash, and independent vector and result checks continue.

2. **Canonical shape and trust bindings remain intact.** Authority validation still requires the direct-construction object to contain exactly `proof_ref`, rejects the unsupported `direct_construction_evidence` field, and requires the reference to be a nonempty string before resolution. The correction introduces no compatibility branch, aliases, coercion, schema change, or fallback beyond the existing lookup of a valid local identifier. It changes no source, host, constructor-span, output hash, receipt, type, namespace, or graph validation. This statement concerns the bounded correction and its direct-construction boundary; it is not a fresh audit of every historical schema convention.

3. **Permanent regressions detect the defect.** The new public matrix covers valid, null, integer, unknown-string, empty-string, list, and object references at the single Data argument and both Data positions in the two-input fixture. All seven public routes require structured API errors or ordinary integer CLI statuses; valid controls require exactly no errors. The standalone outcome matrix exercises both qualified lookup and forced local fallback. It enrolls string identities such as `"[]"` before replacing the reference with the malformed value, so acceptance through stringification is observable. The later-result test requires the independent result-identity diagnostic after malformed list/object references. The public enrollment keeps the fixture's OCaml host bytes at `src/cabol.ml` and checks scratch-ledger byte integrity. It does not replace a production validation decision with a test stub.

4. **No weakening.** AST comparison found 98 existing test methods unchanged, with three added methods and no removals or duplicate method names: 101 total. The production change is only seven added and three removed lines in `validate_outcomes`. An AST comparison confirmed that all other module statements are identical to the base. `git diff --check` passed.

Independent verification, all run from the clean candidate root:

```text
python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py
  OccurrenceSchemaV2Test.test_runtime_proof_references_return_structured_errors_on_all_routes
  OccurrenceSchemaV2Test.test_runtime_proof_references_guard_qualified_and_local_outcomes
  OccurrenceSchemaV2Test.test_runtime_proof_references_preserve_later_result_diagnostic
  OccurrenceSchemaV2Test.test_expression_and_argument_spans_are_required_and_nonzero
  OccurrenceSchemaV2Test.test_virtual_origin_must_belong_to_the_pinned_row
  OccurrenceSchemaV2Test.test_constructor_proof_valid_controls
  OccurrenceSchemaV2Test.test_products_registry_spelling_is_canonical_on_all_routes
```

The displayed lines form one argument vector, executed with `subprocess.run(..., timeout=60)`. **Exit 0; seven tests passed in 30.259 seconds.**

Scratch evidence directory:

```text
/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-42d-independent-319754r2
```

```text
python3 -B <evidence>/sensitivity.py
  Outer subprocess timeout: 60 seconds. Collector exit: 0.
python3 -B <evidence>/probes.py
  Outer subprocess timeout: 45 seconds. Probe exit: 0.
```

- **Sensitivity:** the reviewer independently compiled the base `validate_outcomes` function into both schema module instances in memory. No candidate file was edited. The three permanent regression methods produced **74 assertion failures and 8 errors** under that mutation; each method detected the old behavior. The permanent public helper's exact integer-status assertion failed separately **8 times for `checker.main.stage0` and 8 times for `checker.main.audit`**, because the exception path returns a null status in the collector. No valid-control subtest failed. The collector's exit 0 means the expected mutation failures were confirmed, not that the mutated validator passed. Exact failed subtest identities and tracebacks are in `sensitivity.json`.
- **Malformed-reference sweep:** 54 cases across the single-input fixture and both Data positions of the two-input fixture; 216 calls to authority validation, standalone local outcomes, qualified outcomes, and final reconciliation. Each target included an unchanged valid control, a missing reference, null, booleans, integers, a float, empty/unknown strings, and empty/nonempty/nested arrays and objects. Every invalid case returned a nonempty list of strings; every valid control returned exactly `[]`; no exception escaped.
- **Source and span integrity:** six independent cases across all seven public routes, **42 route results**. The valid control passed exactly. Changed producer source hash, missing producer host, out-of-range producer span, out-of-range proof constructor span, and substituted constructor text all retained their specific rejection diagnostic. Public enrollment used `src/cabol.ml`; all scratch ledgers remained byte-identical through validation. Results are in `probes.json`. The retained virtual-origin and required-span tests also passed in the focused command above.

Integrity at review completion:

```text
candidate HEAD: 42dfacefc5335a1580f64179d63eeb4e102578ac
candidate tree: 99eb410cfde31d188e7831bd968f34244cde62ac
candidate status: clean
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

The controller ledger was already modified before review and was hashed only. This review writes and commits only this report in the controller repository. No candidate edit, full/heavy gate, integration, push, stage advancement, or language completion claim is part of this acceptance.
