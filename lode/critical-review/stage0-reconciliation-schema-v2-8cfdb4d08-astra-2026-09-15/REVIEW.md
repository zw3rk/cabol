**REJECT — correction checkpoint only.**

Reviewed immutable range `d10d866582deb9c6a73039804d2544a51c0bb9e1..8cfdb4d085171523914d246682b2878901b1f87d`, the resulting implementation, applicable instructions and goal, and both preserved rejections. Only the assigned schema and test files changed.

1. **Medium — Malformed candidate fields still pass every public validation path.**

   With the enrolled authority fixed:

   - `reconciliation.outcomes.schema = []`, `{}`, `null`, Boolean, or integer passes `validate_document`, `--stage0-audit`, and `--audit`.
   - An observed result containing `observation.dependency_id = []`, `{}`, or Boolean also passes all three.

   The keyed-outcomes branch bypasses validation of its outer envelope at [schema:1616](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1616). The observed branch at [schema:714](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:714) ignores the supplied dependency identifier.

   Evidence: [public-outcome-schema-results.json](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-8c-independent-p7_0e2ij/public-outcome-schema-results.json) and [public-residuals-results.json](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-8c-independent-p7_0e2ij/public-residuals-results.json). All candidate files remained byte-identical during validation.

2. **Medium — Adjacent malformed authority identifiers still raise host exceptions.**

   Coherent temporary enrollments produce these results:

   | Malformed field | Public result |
   |---|---|
   | `hosts[0].kind = []` | Loader and all three validation paths raise `TypeError` |
   | `occurrences[0].host_ref = {}` | Same |
   | `occurrences[0].sink_ref = []` | Same |
   | `products[0].producer = {}` | Loader returns errors; `validate_document` and both audits raise `TypeError` |

   Unchecked lookups remain at [schema:1280](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1280) and [schema:831](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:831).

   These authority probes used temporary Git enrollments with coherent hashes. Only the catalog hash constant was changed in memory to admit those fixture roots. They do not demonstrate replacement of the production trust root.

   Evidence: [authority-identifier-shapes.json](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-8c-independent-p7_0e2ij/authority-identifier-shapes.json) and the public residual results above.

3. **Medium — Two regressions remain insensitive to their intended fixes.**

   - **Implicit domain:** [test:3264](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:3264) changes the dependency’s explicit domain. Removing **only the implicit-domain receipt comparison** leaves this test green. An independent auxiliary compile receipt with the wrong domain then changes from rejection to acceptance. The whole-validator mock does not establish the narrower protection. Evidence: [implicit-test-sensitivity.json](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-8c-independent-p7_0e2ij/implicit-test-sensitivity.json).
   - **Closed non-invocation observation:** [test:3178](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:3178) changes evidence also used by the closed dependency. Dependency validation rejects it independently. Restoring the old observation check leaves all four focused classification/non-invocation tests green, while the independent candidate-only garbage-observation case becomes accepted. Evidence: [classification-test-sensitivity.json](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-8c-independent-p7_0e2ij/classification-test-sensitivity.json) and [classification-independent-mutant.json](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-8c-independent-p7_0e2ij/classification-independent-mutant.json).

The runtime identity correction passed **372 independent cases**, including all three runtime verdicts, malformed full identities, equal-content namespace substitution, peer-owned `content_ref`, and conflicting local content names. Classification enforcement passed **16 independent closed/open cases** across legacy execution and classification dependencies. These implementation fixes hold; the classification regression still needs repair.

The alias and mixed-cycle regressions are corrected. Their canonical digests and source slices are coherent. The alias test fails against rejected `f2d1f84c3`; removing declared namespaced edges makes the mixed-cycle test fail. Evidence: [test-quality-results.json](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-8c-independent-p7_0e2ij/test-quality-results.json).

Verification:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 180 \
  make test-locked-surface-reconciliation-schema
# exit 0: 48 legacy + 69 schema tests; schema suite 17.619s

PYTHONDONTWRITEBYTECODE=1 timeout 420 python3 \
  /tmp/schema-v2-correction-probes.zklvug6x/run_graph_checkpoint_gate.py \
  --candidate-root /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 \
  --candidate-commit 8cfdb4d085171523914d246682b2878901b1f87d
# exit 1: graph 9, context 6, original full92 pass.
# Three old runtime positive fixtures omit newly required identities.
```

Copies with explicit canonical artifact/product/producer identities passed runtime **67/67**, evidence **41/41**, and implicit-domain **2/2**. Expected outcomes were unchanged; raw failures were retained.

Reproducible scripts and results are in [the independent evidence directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-8c-independent-p7_0e2ij):

- `timeout 90 python3 …/probe_checkpoint.py`
- `timeout 90 python3 …/probe_identity_and_closure.py`
- `timeout 90 python3 …/probe_test_quality.py`
- `timeout 70 python3 …/probe_public_residuals.py`
- `timeout 45 python3 …/probe_public_outcome_schema.py`

The broad public Cartesian probe reached its 120-second bound after 540 completed calls. Its partial results are retained; it is **not** reported as a completed passing gate. The focused public reproductions completed.

Correction order: add focused failing controls for findings 1–2; repair their type/envelope checks; repair both insensitive regressions using independently selected evidence; rerun the bounded Make gate and affected matrices; freeze a new candidate for fresh review.

Both `git diff --check` commands passed. `git status --short --untracked-files=all` is empty. HEAD remains `8cfdb4d085171523914d246682b2878901b1f87d`. No checkout file or commit changed.

**Campaign build lease released.** Constructor/direct-proof, pinned-source, migration-conflict, permanent full92, and overall final acceptance remain deferred. This rejection does not authorize merging and makes no overall schema acceptance claim.
