**REJECT — constructor/direct-proof qualification remains incomplete. No later tranche may proceed.**

Candidate: `e5516537cc311ddc203eb357642ce347f078579d`.
Reviewed range: `e3d06c38dab9042f0db2b14dfbfc5c25596ae8c5..e5516537cc311ddc203eb357642ce347f078579d`; accepted base `6a7a180681c753c20078cd24215f36893d1d6674` consulted through the frozen work order.
Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`.
Evidence: `/tmp/schema-v2-e551-independent-7bqnx92c`.

This independent read-only review consulted applicable project instructions, the active locked-five-language goal, exact prior e3 review, frozen next-tranche review, current schema, tests and complete two-file delta. No applicable CONTEXT.md was found. This decision concerns this tranche only.

1. **P1 — constructor input source and literal bindings remain unchecked.** At `locked_surface_occurrence_schema.py:1382–1385`, a source input is checked only for a locally existing ID. The four prior mutations still return exactly zero errors/status on all seven public paths: select `program-source` instead of the literal token; add `authority_id="absent"`; add contradictory `source_id="absent"`; or move the argument span onto the first `F` of the constructor. That is 28 false accepts, with coherent authority/catalog pins, semantic digests, expected documents and runtime receipts. The unchanged control passes every path. At lines 1361–1379, constructor product inputs also lack the ordinary argument alias and cross-authority declaration checks at lines 1482–1485 and 1517–1534. The correction must reuse consistent source/product identity and namespace rules, bind literal content to the actual host token, and preserve distinct source and typed input roles. No interpreter is needed.

2. **P1 — the nullary admission rule can erase a known argument.** At lines 1337–1346, supplying `arguments=[]` and `nullary={"owner":"controller","work_package":"stage0"}` is sufficient. Independently applying precisely that mutation to the unchanged `Fixture.Data.Int 0` fixture returns zero direct-validation errors. The proof, host and expression still contain the known `0` input. The valid literal control also returns zero errors. Owner/work-package labels alone do not establish the frozen independently admitted nullary construction. `nullary-results.json` preserves both cases. No claim is made that this additional case was exercised through all public paths; the four preceding input cases were.

3. **P1 — the new public helper is not a valid enrollment control.** `test_locked_surface_occurrence_schema.py:4401–4531` normalizes a private copy's census/path/row metadata, but `run(candidate)` enrolls the caller's unnormalized candidate. Passing the unchanged runtime fixture through this helper yields an empty direct-validation result but errors on every other path. Loader errors include census mismatch, unknown occurrence rows and physical-host source mismatch. Document validation also has mismatched frozen authority/catalog metadata. Both CLI flags return status 1 for this valid fixture. `permanent-helper-valid.json` preserves exact outputs. Shape/hash/span assertions at lines 4297, 4309 and 4324 only require truthy strings. The helper also converts Python exceptions into nonempty `EXCEPTION ...` strings, and CLI results are nonempty even for `status=0`. These assertions do not prove structured refusal or either CLI status. No scratch-ledger before/after assertion is present. C01–C10 do require their intended diagnostic; the invalid baseline particularly undermines the new broad shape families and required valid public controls.

4. **P1 — required permanent coverage remains missing, including the old cycle repair.** The old `direct-occurrence-proof-cycle` at lines 1725–1742 still selects occurrence `call` as a direct-proof producer, without a canonical constructor registry record. Narrowly removing only graph edges incident to its `direct-plan` product leaves the permanent method passing: one test, zero failures/errors. Its remaining diagnostic is solely `product proof direct-proof producer must resolve in producers registry`. This repeats the demonstrated false-positive cycle regression from the prior review. The new graph test uses literal constructor bytes while substituting product inputs and whole-expression argument spans; it does not supply the required faithful mixed/source/typed constructor chain and complete catalog graph matrix.

The deletion in e551 is **95 lines containing three duplicate method definitions, not 95 tests**. At 6acd, those earlier definitions were already shadowed by later methods of the same names. Thus deleting them does not reduce executable coverage relative to 6acd. Across the requested e3-to-e551 range, however, replacing the methods loses the prior 15 named adjacent mutations and four alternative valid controls (renamed output, host content reference, source content reference, equal-byte distinct host). AST inventory records 77 unique tests at e3, 80 definitions/77 unique tests at 6acd, and 77 unique tests at e551. The replacement valid-controls method only runs three direct validations; its sidecar control merely changes kind. Restore the frozen case mapping and public controls, rather than relying on unchanged method counts.

5. **P2 — explicitly declared null output type is treated as absent.** At schema line 1330, `output_record.get("type") is not None` skips agreement when a record explicitly declares `type=null`. The independent direct probe returns zero errors. The frozen rule requires every declared output type to agree. Presence and exact value must be checked separately. The previously reported concrete `type="Other"` case now rejects through every public path.

The correction does make substantive progress. All historical C01–C10 and fifteen adjacent cases reject through all seven public paths, with 175 intended-diagnostic assertions passing. All five original valid controls pass every path. The prior malformed producer list/map kind cases now produce errors rather than exceptions. An independent complete field/span collector executes 170 malformed cases: zero false accepts, zero exceptions. Those cases cover absent/null/true/false/integer/list/map/empty values for the listed mandatory producer/proof fields, and malformed/Boolean/negative/empty/reversed/out-of-bounds spans. Null ordinary producer plus direct construction and wrong non-null output type now reject through every public path.

The faithful graph reproduction is repaired: `A.direct -> A.plan -> B.foreign-plan -> A.direct` now produces a namespaced cycle diagnostic through direct context validation and the real catalog loader, starting from either authority. Its paired DAG returns exactly zero errors on the same four calls. The added context graph includes direct-constructor input edges alongside ordinary inputs and declared dependencies, and iterates products so it retains every output. This closes the specific missing-edge counterexample. It does not replace the outstanding permanent faithful graph matrix or exact constructor input namespace checks.

Across historical10, adjacent15, controls5 and focused-adjacent, 336 public calls completed with zero exceptions and unchanged scratch ledger bytes. Four malformed cases falsely accept; other expected results hold. The fixed-catalog probe separately changes proof bytes without repinning: the loader and each CLI reject hash drift, and the ledger stays unchanged. These coherent malformed enrollments do not demonstrate replacement of the production catalog.

The pure Make gate passes: 48 legacy tests in 0.054s and 77 schema tests in 62.949s. Passing it does not resolve the independent findings. Narrow old-cycle sensitivity was rerun and survives. At the controller's request to finish the bounded rejection promptly, a full new-predicate/public-path sensitivity sweep, additional qualified graph variations and separate focused red-commit replay were not run. The next independent review must run those after the coherent permanent helper and fixtures are repaired. A prepared `probe_new.py` was not executed and supplies no finding evidence. The small nullary probe initially had a scratch-script parenthesis SyntaxError; its original source is preserved as `nullary_probe.initial.py`, and the corrected probe then exited 0.

The next correction remains confined to:

```
scripts/test/family/locked_surface_occurrence_schema.py
scripts/test/family/test_locked_surface_occurrence_schema.py
```

Follow the existing frozen work order in `lode/critical-review/stage0-reconciliation-schema-v2-next-tranches-astra-2026-09-15/REVIEW.md`, with this bounded sequence:

1. Commit red cases for the four surviving public input mutations and known-argument erasure, the explicit null output type, and the helper's exact zero-error valid baseline. Keep canonical proof/producer resolution and the now-passing historical cases.
2. Repair the actual temporary Git enrollment helper. Normalize candidate and expected metadata consistently; use real loader/document/audit implementations; keep receipts and all pins coherent; return structured results; reject exceptions; assert each diagnostic and each CLI status independently; assert ledger bytes before and after.
3. Implement exact literal/source/product argument identities, alias agreement, namespace declarations and actual source-token spans. Preserve typed-input provenance and the distinction between the expression's host source and its other inputs. Require structurally admitted nullary evidence that cannot erase the known argument. Unsupported construction stays an owned open dependency. Add no compatibility adapter, interpreter, serializer, constructor whitelist or candidate-selected trust mechanism.
4. Restore all fifteen adjacent cases and all five original controls through the required public paths. Add the faithful nonempty source-plus-typed-input constructor/sidecar chain and a genuine nullary control. Repair the old direct-occurrence cycle with a canonical producer and require its cycle diagnostic. Retain the complete self/two-constructor/mixed/qualified/declared/multiple-output/DAG/same-local-ID matrix, including direct context and real catalog loading.
5. Run the frozen focused commands and bounded pure Make gate under the controller lease. Commit green changes, verify the two-file ACL and clean exact SHA, and stop for a fresh independent Astra review. That review must disable each semantic predicate narrowly and test every selected public path, including each CLI independently. No later tranche may proceed from this checkpoint.

Commands actually run from the candidate worktree include:

```sh
# The four replay commands ran sequentially inside a timeout-300 Python driver.
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 /tmp/schema-v2-e551-independent-7bqnx92c/probe_public.py --root /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 --output /tmp/schema-v2-e551-independent-7bqnx92c/historical10
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 /tmp/schema-v2-e551-independent-7bqnx92c/probe_public.py --root /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 --output /tmp/schema-v2-e551-independent-7bqnx92c/adjacent15 --extras
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 /tmp/schema-v2-e551-independent-7bqnx92c/probe_public.py --root /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 --output /tmp/schema-v2-e551-independent-7bqnx92c/controls5 --controls
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 /tmp/schema-v2-e551-independent-7bqnx92c/probe_adjacent.py --root /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 --output /tmp/schema-v2-e551-independent-7bqnx92c/focused-adjacent
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 /tmp/schema-v2-e551-independent-7bqnx92c/graph_probe.py
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 /tmp/schema-v2-e551-independent-7bqnx92c/old_cycle_sensitivity.py
PYTHONDONTWRITEBYTECODE=1 timeout 180 make test-locked-surface-reconciliation-schema
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 /tmp/schema-v2-e551-independent-7bqnx92c/shape_and_test_probe.py
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 /tmp/schema-v2-e551-independent-7bqnx92c/check_results.py
PYTHONDONTWRITEBYTECODE=1 timeout 20 python3 /tmp/schema-v2-e551-independent-7bqnx92c/nullary_probe.py
sha256sum -c /tmp/schema-v2-e551-independent-7bqnx92c/immutable-inputs.sha256
git diff --check e3d06c38d..HEAD
git diff --check
git status --short --untracked-files=all
git rev-parse HEAD
```

All final collector/gate/check invocations above exit 0. Collector exit 0 means collection completed, not qualification. Exact sources, result JSON, logs, input SHA-256 manifest and complete reviewed diff are preserved in this evidence directory. Candidate status is empty and HEAD remains exact. Schema/test/checker/Makefile SHA-256 checks all pass. The requested delta is two files, 350 insertions and 98 deletions. No repository or ledger edit, commit, integration, push, deployment, Dune/Lean build or production generation occurred.

**The serialized campaign build/test lease is explicitly released.** Pinned-source semantics, migration conflicts, full92, final schema acceptance, integration and global Stage 0 closure remain deferred. No later tranche progression is authorized by this rejected checkpoint.
