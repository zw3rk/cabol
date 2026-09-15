**ACCEPT — the immutable test-only correction resolves the d1 analysis/provenance rejection.**

Candidate: `6a7a180681c753c20078cd24215f36893d1d6674`.
Reviewed range: `d1a633072488afd3c76fa488fe220d73fda7fe82..6a7a180681c753c20078cd24215f36893d1d6674`.
Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`.
Evidence: `/tmp/schema-v2-6a-independent-gGVfLU`.

The global/project instructions, locked five-language goal, and preserved d1 rejection were read. No applicable CONTEXT.md exists along the reviewed paths. This accepts the bounded test correction; it does not qualify the overall schema or close previously deferred work.

The permanent test at `scripts/test/family/test_locked_surface_occurrence_schema.py:3733` now retains valid execution observations and adds separate closed analysis and provenance dependencies with their own matching evidence. It tests null, true, false, integer, list, and map evidence.kind values for each dependency. Each mutation reseals the evidence bytes and semantic digest, updates authority/catalog hashes and enrolled pins, and requires the intended dependency-specific diagnostic.

Independent tracing ran the unchanged permanent test twice with identical results. Each run recorded **94 entry-point calls**: seven valid zero-error/zero-status controls; all 12 malformed cases through validate_authority, the real catalog loader, validate_document, schema Stage 0/final audits, and both CLI flags; and the combined malformed case through validate_document and both CLIs. All encoded evidence payloads, content hashes, lengths, and semantic digests were checked. Valid execution receipts remained present. There were no exceptions or ledger writes by the audited entry points.

One nonblocking detail was examined explicitly: the permanent direct validate_document negatives compare the original expected document against the repinned candidate, so they also emit three expected-metadata drift messages. The tests require the specific evidence-kind diagnostic, which prevents those messages from establishing rejection. An additional 13 document calls per trace, using correspondingly repinned expected metadata, returned only the intended dependency diagnostic(s). The initial stricter trace that exposed these additional messages is preserved as `strict-permanent-public-trace.{json,log}`; it is an overstrict probe failure, not a failing committed test or an acceptance finding.

Sensitivity confirms that the repaired test has no demonstrated false-positive seam. Independent mutants remove the analysis binding, provenance binding, or both bindings while retaining payload integrity. All **21 mutant/path runs** fail the permanent test through their intended path, with valid controls still passing and no unexpected test errors. Each narrow mutant makes all six matching malformed inputs return CLI status 0, and the permanent assertions fail. The combined mutant makes all 12 malformed inputs and the combined case return status 0. The two CLI flags were injected separately, so an earlier path failure cannot stand in for either CLI. The direct document assertion also fails when only metadata-drift errors remain.

The earlier **42-case seven-family authority matrix** and runtime-source tests are unchanged and passed in the full focused target. Their retained enrollment/assertion bodies remain sensitive: seven narrow mutants and the combined seven-guard mutant are killed separately through validate_document and both CLI flags; the runtime-source-reference mutant is killed separately through both CLI flags. All **26 retained mutant/path runs** were killed, including 18 CLI runs and eight direct-document runs. Only list/map enumeration was selected for these retained shape-guard sensitivity probes; the focused target executed the full committed six-value matrix.

Verification ran after the controller granted the exclusive campaign lease. No Dune ran. The lease was explicitly released after verification completed.

- Focused Make target: **48 legacy tests passed** in 0.075s; **74 schema tests passed** in 54.416s.
- New permanent public trace: **94 calls plus 13 coherent-document checks per run**, repeated twice with identical results.
- Analysis/provenance sensitivity: **21/21 mutant/path runs killed**.
- Retained guard sensitivity: **26/26 mutant/path runs killed**.
- Range/worktree diff checks and base ancestry: passed.
- Final worktree status: empty; HEAD remains the exact candidate.

Exact bounded commands, run from the candidate worktree:

```sh
review_dir=/tmp/schema-v2-6a-independent-gGVfLU
PYTHONDONTWRITEBYTECODE=1 timeout 180 make test-locked-surface-reconciliation-schema
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 "$review_dir/review_probes.py" trace
PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 "$review_dir/review_probes.py" new-mutants
PYTHONDONTWRITEBYTECODE=1 timeout 240 python3 "$review_dir/review_probes.py" old-mutants
git diff --check d1a633072488afd3c76fa488fe220d73fda7fe82..6a7a180681c753c20078cd24215f36893d1d6674
git diff --check
git status --short --untracked-files=all
git rev-parse HEAD
git merge-base --is-ancestor d1a633072488afd3c76fa488fe220d73fda7fe82 6a7a180681c753c20078cd24215f36893d1d6674
```

All listed commands exited 0. The mutation collectors record intentional test failures as killed mutants, not as product passes. The corrected trace command was repeated; both completed reports match exactly.

The one-file ACL holds: **159 insertions and 19 deletions**, confined to the schema test. AST source comparison confirms that only `test_valid_closed_analysis_and_provenance_have_exact_zero_errors` changed. The schema implementation, checker, and Makefile hashes match d1 exactly. `immutable-checks.json`, `reviewed.diff`, and `review-summary.json` retain these checks. Detailed results are in `permanent-public-trace{,-first}.json`, `analysis-provenance-path-sensitivity.json`, `retained-guard-path-sensitivity.json`, and their logs and mutation sources.

No repository edit, commit, integration, push, or deployment occurred. Broader historical sweeps, constructor/direct-proof qualification, pinned-source semantics, migration-conflict, permanent full92, and overall schema acceptance were not rerun or expanded by this test-only review.
