**REJECT — the required permanent public-path shape matrix remains incomplete.**

Candidate: `9a37b8a1b99126f269fa65bb3e01425dfc95cfa5`.
Range: `8bcfd95cfd4add43d4173b090519bb8864cd0fce..9a37b8a1b99126f269fa65bb3e01425dfc95cfa5`.
Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`.
Evidence: this directory.

Applicable global/project AGENTS, the locked five-language goal, and the preserved 8bc rejection were read. No applicable CONTEXT.md exists along the reviewed paths. This is a test-quality correction review; implementation files are byte-identical to 8bc.

1. **Medium — seven-family coverage still omits required malformed shapes and public paths.** At `scripts/test/family/test_locked_surface_occurrence_schema.py:3573`, the actual seven families are now correct: dependency kind, occurrence row ID, occurrence stage ID, argument resolution kind, runtime sink reference, runtime product reference, and source local ID. However, each receives only `[]`. The requested `{}`, `null`, `true`, `false`, and integer cases are absent from this matrix: 7 of 42 required family/shape cases are retained, leaving 35 missing. Its negative checks use validate_authority, audit_reconciliation for Stage 0/final, and validate_document with three loader/catalog functions mocked. There is no real loader, schema audit_document, or either CLI enrollment for these seven cases.

   Independent sensitivity confirms the improvement and its limit. Each narrow guard-removal mutant fails exactly its intended direct seven-family subtest. The combined mutant fails all seven subtests. Nevertheless, both relevant CLI test methods remain green with each of the seven narrow mutants and with all seven guards removed together. Results and exact mutant sources are in `new-test-sensitivity.json`, `probe_new_tests.py`, and the per-mutant `.py` files. Fix: retain the coherent seven-by-six matrix through loader, validate_document, schema Stage 0/final audits, and both CLI paths, with accepted controls and intended structured-error assertions.

2. **Medium — closed analysis/provenance controls and specific rejection assertions are still missing.** At test lines 2540–2541, only analysis negatives are constructed by changing an execution dependency and its observation receipt. There is still no paired valid closed analysis enrollment and no provenance evidence-kind matrix. `test_closed_analysis_dependency_needs_its_own_evidence_and_domain` also only pairs the negative analysis dependency with an execution control. The new loops still assert merely nonempty errors or a nonzero CLI result. They do not require the intended shape diagnostic or exclude unrelated causes, as explicitly requested by the prior review.

   The catalog repinning and evidence-payload resealing at lines 2551–2567 are correctly added. The unchanged CLI fixture now explicitly asserts zero validate_document errors. The actual seven-family fixture also has a zero-error validate_document control under its complete mock. These corrections resolve those specific previous findings; they do not supply the missing closed analysis/provenance controls or public seven-family matrix.

The new runtime-source CLI fixture at line 3640 genuinely changes runtime occurrence argument 1 to a source, updates its identities and runtime vector, and reseals the receipt. Its valid validate_document and both CLI controls pass. The runtime-source guard-removal mutant now fails the direct source test twice and the new CLI test with two TypeError errors, one per list/map subtest. The older main CLI method remains green. Under the mutant, each new CLI subtest aborts at its first CLI call, so those two errors alone are not independent mutant evidence for the final CLI call.

Commands run from the candidate worktree under the exclusive controller-scheduled campaign lease, with PYTHONDONTWRITEBYTECODE=1:

```sh
timeout 180 make test-locked-surface-reconciliation-schema
timeout 240 python3 /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-9a-independent-3vh2_tj9/probe_new_tests.py
git diff --check 8bcfd95cf..HEAD
git diff --check
git status --short --untracked-files=all
git rev-parse HEAD
```

Both bounded commands exited 0. Make passed 48 legacy tests (0.070s) and 73 schema tests (68.791s), 121 total. The sensitivity collector completed 40 method invocations: four current controls passed, all seven narrow guards and the combined mutant were killed by the intended direct test, and the runtime-source mutant was killed by the new source tests. Deliberate mutant failures are recorded as failures, not acceptance passes.

The exact one-file test ACL holds: 167 insertions and 45 deletions in the schema test file only. Both diff checks passed; final status is empty and HEAD remains the exact candidate. `immutable-checks.json` records matching implementation hashes against 8bc. No Dune, checkout edit, commit, integration, or push occurred.

Per the controller's follow-up to finish the current sensitivity checks and finalize without broader exploration, the 172-public, 888-identity, 180-repeat, and four-stale-fixture/41-of-41 matrices were not rerun at this checkpoint. Their preserved 8bc evidence remains in `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-8bc-independent-1r3jylza/`. Its four stale fixtures lack required explicit runtime identities; its adapted fixtures pass 41/41. Those are prior results, not new 9a runs, and the identity checks must remain.

Constructor/direct-proof, pinned-source semantics, migration-conflict, permanent full92, and overall schema acceptance remain deferred. This rejection does not authorize integration or imply a new implementation defect.
