**REJECT — complete constructor/direct-proof tranche.**

Reviewed immutable range `6a7a180681c753c20078cd24215f36893d1d6674..401b626f1ac1cb296899e424bbb080b2e7aedc9f` in `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`. Applicable instructions, the active locked-five-language goal, original schema design, frozen constructor work order, all 24 preserved schema-v2 reviews, focused 401b acceptance, and official full-gate receipt were consulted. No applicable CONTEXT.md exists along the reviewed paths. The candidate remained clean and unchanged. This decision covers the cumulative constructor tranche; it does not reopen deferred pinned-source, migration-conflict, permanent full92, or final-schema tranches.

1. **P1 — the required source-plus-typed-product sidecar positive still does not match valid source.** At `scripts/test/family/test_locked_surface_occurrence_schema.py:6096`, the permanent fixture enrolls:

   ```ocaml
   let source = Fixture.source
   let plan = Fixture.compile source
   let boxed = Fixture.Box source plan
   ```

   The exact last line is invalid OCaml syntax. Independent `ocamlc -stop-after parsing -c invalid_sidecar.ml`, using Nix-provided OCaml 5.3.0 with a 15-second limit, exits **2** at `plan` with `Error: Syntax error`. A paired syntax control changing only that expression to `Fixture.Box (source, plan)` exits **0**. This parsing-only control does not claim to establish its types or constructor semantics.

   The same fixture inherits `sinks[0].resolved = "Cabol.compile"` from `authority()`, although its exact occurrence slice is `Fixture.compile source`. It provides no enrolled Fixture module that could establish its declared Plan products. Its permanent test passes, and its clean authority returns five empty error lists plus two CLI statuses **0**, with empty stderr and unchanged ledger bytes.

   This leaves the frozen faithful nonempty constructor/sidecar chain requirement unsatisfied. Correct the fixture's source, exact callee, admitted module/type facts, input spans, products, proofs and receipt bindings together. Include this factory in permanent source parsing/type and sink-identity checks, then retain its all-seven-route positive and intended negative assertions. The shared validator does not need an OCaml interpreter. Evidence: `finding-sidecar.json`, `invalid_sidecar.ml`, and `parsed_sidecar.ml`.

2. **P2 — two new constructor branches raise host exceptions for malformed JSON data.** At `locked_surface_occurrence_schema.py:1371`, nullary-dependency validation iterates `dependency_subject["stages"]` without checking that it is a list. Starting from the actual runtime fixture, retain an owned open provenance dependency, set the constructor's `arguments=[]` and `open_dependency` to that dependency, and set its occurrence's stages to null, true, false, or 7. Each case raises **TypeError on all seven routes**, before the normal fail-closed nullary diagnostic.

   At `locked_surface_occurrence_schema.py:1318`, setting only the direct proof's constructor string to escaped U+D800 raises **UnicodeEncodeError on all seven routes**. The candidate is serializable, parseable JSON; its semantic registry and enrollment hashes are recomputed coherently. The UTF-8 conversion must return a structured malformed-constructor diagnostic instead of escaping as an exception.

   The unchanged literal control passes every route. The same nullary dependency with valid stages returns structured errors and both CLI statuses **1**, preserving the intended nullary refusal. The five malformed cases yield **35 route exceptions**; all scratch ledgers stay byte-identical. Check the stage-list shape before iteration and handle invalid UTF-8 text explicitly. Add paired permanent tests that require structured errors, the intended diagnostic, and an integer nonzero status independently for each CLI. Evidence: `finding-structured-errors.json` and reproducible `review_probes.py findings`.

The production catalog boundary is intact. These exception probes enroll separately controlled malformed fixture authorities with coherent hashes; they do not show that a submitted production ledger can replace the pinned catalog. No production authority, catalog, or ledger was modified.

The cumulative review confirms substantial retained repairs: canonical direct-proof provenance and local producer resolution; mandatory source/host/output fields and exact byte bindings; constructor input aliases and foreign declarations; unconditional nullary closure refusal; combined ordinary/constructor/declared graph construction preserving each product; coherent reused enrollment controls; corrected tuple outputs and projections; recursive application spans; source-changing DAG controls; and current combined-source factory returns. Historical C01–C10/A01–A15 and their public assertions remain in the permanent matrix. The two findings above concern requirements within this same tranche, not a new source-census scope.

Independent lightweight verification:

- **9 focused permanent tests pass in 3.990 seconds**, covering constructor controls, reused enrollment, foreign declaration/alias checks, fixed catalog refusal, tuple bindings, recursive spans, source-changing DAGs and factory returns.
- **146 coherent direct malformed-shape cases** all return structured refusals: 17 required producer/proof fields times eight absent/malformed values, plus ten direct-construction forms.
- **Three ordinary/multiple-output cycle/DAG pairs pass 42 route assertions**. Cycle list results contain only the exact namespaced-cycle diagnostic; DAG lists are empty and CLI statuses are 0 with empty stderr. This collector was repeated with validation supplied by freshly computed `checker.expected_document(root)`; its 18 document calls preserve the same results. Every scratch ledger remains unchanged.
- The existing sidecar permanent method passes while independently exposing finding 1. Its exact-host parser negative and paired syntax-only positive give exits 2 and 0.
- Base ancestry, cumulative and worktree diff checks pass. The cumulative ACL is exactly the schema and test files: **2,497 insertions, 42 deletions**. Test methods increase **74 to 91**, without removals or duplicate definitions.

Exact bounded probe commands, from the candidate worktree:

```sh
review_dir=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-401b-final-8b8ywclv
env PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 30 python3 -B "$review_dir/review_probes.py" findings
env PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 30 python3 -B "$review_dir/review_probes.py" sidecar
env PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 45 python3 -B "$review_dir/review_probes.py" retained
env PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 45 python3 -B "$review_dir/review_probes.py" graph
git merge-base --is-ancestor 6a7a180681c753c20078cd24215f36893d1d6674 401b626f1ac1cb296899e424bbb080b2e7aedc9f
git diff --check 6a7a180681c753c20078cd24215f36893d1d6674..401b626f1ac1cb296899e424bbb080b2e7aedc9f
git diff --check
git status --short --untracked-files=all
```

All collector/check commands exit **0**. Collector completion does not qualify the recorded exceptions or invalid source as passing behavior. Exact parser commands, outputs, source hashes and their 15-second bounds are retained in `finding-sidecar.json`. Initial exploratory results remain in `adjacent-results.json` and `sidecar-results.json`; the first parser filename produced an unrelated module-name warning. The final underscore-named parser files remove that warning and reproduce only the syntax error. All evidence is outside the candidate worktree.

The official Make gate was **not rerun**, as instructed. Its preserved receipt records exit 0 with **48 legacy tests plus 91 occurrence tests**. The full permanent constructor Cartesian matrix, new-predicate removal sweep, broad historical matrices, complete host compiler matrix, Dune, Lean and production generation were not rerun. The smallest useful next verification is the corrected sidecar positive and paired malformed-constructor routes, followed by the affected permanent controls and fresh immutable review. Preserve the existing nullary fail-closed rule and source/type assertions.

Final immutable identity:

```text
branch: controller/stage0-ledger-v2-correction-20260915
HEAD: 401b626f1ac1cb296899e424bbb080b2e7aedc9f
status: clean
schema SHA-256: 5a8de5886aab2b1f6903b3d1b02be347f60965f9434679aa334a67532827b15a
test SHA-256: ea5021a4055acba1ff4400bdcdf6cebf851fec569d97184c4bdf2f1efcaff06d
checker SHA-256: b48c3ceaf02847c9501eee3476171234bce561097eb022125fbca644dd8c5104
candidate ledger: 10,818,856 bytes; e7db2546a45db3b7450f046cb6003bf4d69b37814823ef42770c0a555aa463e9
controller ledger: 11,628,007 bytes; 8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185
```

All nine protected file hashes match their before-probe values. `before.json`, `after.json`, `git-checks.json`, `test-inventory.json`, and `review-input-hashes.json` retain the boundary evidence and all 25 review/gate document digests. No repository edit, commit, integration, push or deployment occurred. No heavy build lease was requested or held.
