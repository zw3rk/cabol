**REJECT — permanent regression coverage at this correction checkpoint.**

Candidate: `8bcfd95cfd4add43d4173b090519bb8864cd0fce`.
Reviewed range: `3c4e87c86ee2d6349f5aae59d73ba050c3446f6e..8bcfd95cfd4add43d4173b090519bb8864cd0fce`.
Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`.
Evidence directory: `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-8bc-independent-1r3jylza`.

Applicable project instructions, the locked five-language goal, and preserved schema design/rejection reviews through 3c were read. No applicable CONTEXT.md exists along the reviewed paths. The correction implementation passes the independent malformed-shape probes. Rejection concerns the explicitly required permanent paired tests.

1. **Medium — the seven previously corrected authority families remain unprotected by the permanent suite.**

   `test_original_seven_shape_families_have_paired_public_controls` at `scripts/test/family/test_locked_surface_occurrence_schema.py:3567` enumerates reconciliation/outcomes fields. Those are not the seven authority families in the 96c/3c reviews: dependency kind, occurrence row ID, occurrence stage ID, argument resolution kind, runtime sink reference, runtime product reference, and source local ID.

   Removing each corresponding 3c guard independently leaves all three new or extended tests green: the named seven-family test, the runtime-source-reference test, and `test_main_cli_uses_committed_census_and_catalog_obligations`. More strongly, **the complete 72-test schema suite passes with all seven guards removed simultaneously**. The same combined mutant passes its valid control but raises **14 exceptions for the seven list/map pairs**. This is a demonstrated regression gap, not a naming complaint.

   Exact mutants are retained as `dependency-kind.py`, `occurrence-row-id.py`, `occurrence-stage-id.py`, `argument-resolution-kind.py`, `runtime-sink-ref.py`, `runtime-argument-product-ref.py`, `source-local-id.py`, and `all-seven-guards-removed.py`. Their exact replacements are in `probe_new_tests.py`; results are in `new-test-sensitivity.json`, `all-seven-full-suite-result.json`, and `seven-mutant-counterexamples.json`.

   Required correction: retain the actual seven-family matrix with coherent hashes and accepted controls through the loader, validate_document, Stage 0/final schema audits, and both CLI paths. Require each narrow guard-removal mutant to fail its intended permanent test.

2. **Medium — the new public-path assertions contain unrelated rejection causes and omit the runtime-source CLI branch.**

   At test lines 2538–2570, the authority/catalog hashes are rewritten but `OCCURRENCE_CATALOG_SHA256` remains pinned to the original catalog. All seven new mutations therefore have catalog-drift errors before their intended assertion is assessed. The following older mutation loop correctly repins this constant. The evidence-kind mutations also change the enclosing evidence kind without resealing its encoded payload. There is no coherent valid analysis/provenance enrollment paired with these new negatives.

   The new source-reference CLI cases mutate the compile occurrence. They do not exercise the runtime lookup fixed at schema line 871. The exact `runtime-source-ref.py` mutant reintroduces that lookup exception: the direct runtime-source test fails twice, but the extended CLI test still passes. The direct test at test line 3620 has no valid runtime-source control and does not call validate_document or either CLI.

   The new seven-family test's validate_document branch also has no passing control. Its unchanged fixture yields **1,131 errors** under its own mock and candidate working directory, starting with `migration ledger frozen field drifted: schema`; the partial mock allows production legacy-catalog validation as well. Its `assertTrue(errors_validate)` cannot establish rejection for the intended shape. See `new-seven-valid-control-errors.json`.

   Required correction: use coherent temporary enrollments, repin their catalog hashes, reseal changed evidence payloads, and assert accepted controls on every tested entry point. Exercise an actual runtime source argument and both closed analysis/provenance dependency kinds. Check the intended structured errors, not merely any error or nonzero exit.

Independent behavior verification:

- Focused Make target: **48 legacy + 72 schema tests passed**, schema suite 32.005 seconds.
- Seven authority families: **172 public probes**, zero exceptions or mismatches.
- Adjacent authority shapes: **112 public probes**, zero exceptions or mismatches.
- Fifteen valid/malformed fixtures across loader, validate_document, schema Stage 0, schema final, CLI Stage 0, and CLI final, twice each: **180 calls**, zero exceptions/mismatches or nondeterministic results. This includes evidence.kind list/map under separate closed analysis and provenance dependencies, runtime source_ref list/map, and occurrence stages null/true/false/integer. Every ledger remained byte-identical.
- Identity sweep: **888 cases**, zero exceptions.
- Runtime identities **372**, classification closure **16**, authority identifiers **60**, and evidence **41**: zero mismatches or exceptions. Explicit-identity runtime matrix **67/67** passed. Nested candidate matrix **480** had no exceptions. Existing alias and mixed-cycle tests remain sensitive.

The four reported non-acceptance mismatches reproduce in `raw-reported-four/evidence-checkpoint-results.json`. All four omit required runtime artifact identities; the three runtime audits also omit product/producer identities. This includes the `valid-closed-execution` authority-only case: authority validation examines its retained runtime receipt. Adding explicit canonical artifact/product/producer identities and resealing payloads/digests, while preserving expectations and source contents, yields **41/41**, recorded in `explicit-identities-reported-four/evidence-checkpoint-results.json`. These are stale fixture representations, not defects introduced by 8bc. The required identity checks must remain.

TDD and immutable boundary:

- `31554d669c029a3ed02315c9c22d1f06a4304b64` adds tests only; `8bcfd95cfd4add43d4173b090519bb8864cd0fce` changes guards only. Running the current three affected test methods against the exact 31554 schema gives two runtime-source failures and five CLI-method failures; the new seven-family method was already green. At 8bc all three pass. Thus the new three-family bugs have red/green history, but the seven-family coverage requirement was missed.
- Exact two-file ACL holds: only the schema and its test file changed, 112 insertions and 4 deletions. Both diff checks pass. Final status is empty, and HEAD remains the exact candidate. `immutable-checks.json`, `source-hashes.json`, and `reviewed.diff` record this.
- No checkout files, commits, catalog trust root, or working ledger were changed. No push, merge, or deployment occurred. All in-memory mutants and fixtures reside in reviewer scratch space.

Reproducible commands, run from the candidate worktree with `PYTHONDONTWRITEBYTECODE=1`:

```sh
review_dir=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-8bc-independent-1r3jylza
timeout 180 make test-locked-surface-reconciliation-schema
timeout 180 python3 "$review_dir/probe_current_public.py"
timeout 45 python3 "$review_dir/probe_adjacent_identity_sweep.py"
timeout 120 python3 "$review_dir/probe_extra_controls.py"
timeout 160 python3 "$review_dir/probe_new_tests.py"
timeout 90 python3 "$review_dir/probe_full_seven_mutant.py"
timeout 30 python3 "$review_dir/prove_seven_mutant.py"
timeout 180 python3 "$review_dir/run_preserved.py"
CANDIDATE_ROOT="$PWD" timeout 60 python3 "$review_dir/raw-reported-four/probe_evidence_checkpoint.py"
timeout 30 python3 "$review_dir/adapt_reported_four.py"
CANDIDATE_ROOT="$PWD" timeout 60 python3 "$review_dir/explicit-identities-reported-four/probe_evidence_checkpoint.py"
git diff --check 3c4e87c86ee2d6349f5aae59d73ba050c3446f6e..8bcfd95cf
git diff --check
git status --short --untracked-files=all
git rev-parse HEAD
```

All commands/collectors exited 0; deliberately failing mutation tests and stale-fixture mismatches are recorded inside their result files, not represented as passing acceptance. Individual preserved subprocess commands, bounds, exits and elapsed times are in `preserved-commands.json`.

Constructor/direct-proof, pinned-source semantics, migration-conflict, permanent full92, and overall schema acceptance remain deferred. Those items are not grounds for this checkpoint rejection. No overall schema acceptance or integration is authorized.
