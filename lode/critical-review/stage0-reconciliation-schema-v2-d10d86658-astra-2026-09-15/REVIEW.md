**REJECT** correction checkpoint `d10d866582deb9c6a73039804d2544a51c0bb9e1`.

I reviewed the exact range `f2d1f84c3d7d3f423db1424dcecc869511942fb7..d10d866582deb9c6a73039804d2544a51c0bb9e1`, applicable instructions, active goal, and prior rejection. Only the two assigned schema/test files changed. No applicable `CONTEXT.md` exists along these paths.

Four material findings remain:

1. **High — Runtime artifact identities are still not fully bound.**

   At [schema line 251](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:251), `artifact_identity.kind` is ignored. The lookup forces `"artifact"`. Non-object supplied identities silently fall back to the local artifact. At [line 832](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:832), the runtime comparison checks the artifact’s local ID and hash but does not bind its complete identity to the selected product.

   Coherent final-audit probes accepted:

   - `artifact_identity.kind = "source"`;
   - an identity without `kind`;
   - `artifact_identity = []` or `null`;
   - an artifact identity naming enrolled authority `B` while the actual argument selects the local product, when both artifacts have identical bytes.

   The wrong-kind case also passes the public loader, `validate_document`, `--stage0-audit`, and `--audit`.

   There is also a qualified positive regression: [line 261](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:261) decodes a peer artifact with the current authority’s content resolver. Replacing a valid peer artifact’s inline content with an equivalent peer-owned `content_ref` makes the previously accepted qualified control fail with `runtime artifact bytes are not bound`.

   **Required:** validate every supplied identity’s shape, namespace, kind, and local ID; bind it to the selected product’s artifact identity; resolve content through the artifact’s owning authority. Retain equal-content namespace substitution and qualified `content_ref` controls.

2. **High — Non-invocation observations still accept arbitrary evidence when the dependency is already closed.**

   [Schema line 852](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:852) rejects only `kind: receipt` for a `not-applicable` observation. The correction at [line 1484](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1484) applies to row-local closures. An already closed dependency does not require that closure.

   I enrolled a fixed authority containing a valid closed legacy execution dependency with classification evidence and a separate coherent observation-evidence record. Changing only the candidate observation to select the latter gives:

   ```text
   classification observation: final audit []
   artifact observation:       final audit []
   analysis observation:       final audit []
   garbage observation:        final audit []
   ```

   The candidate-only garbage substitution also passes `validate_document` and both public CLI audits. Their valid classification controls pass.

   **Required:** require classification evidence for every non-invocation observation, regardless of dependency kind or closure state.

3. **Medium — Malformed nested candidate fields still raise host exceptions through all public validation paths.**

   With the enrolled authority unchanged:

   ```text
   phase = []                  TypeError: unhashable type: 'list'
   expectation.guard_ref = {}  TypeError: unhashable type: 'dict'
   observation.actual_verdict = {}
                               TypeError: unhashable type: 'dict'
   ```

   Each exception occurs through `validate_document`, `--stage0-audit`, and `--audit`. Relevant unchecked operations are at [line 623](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:623), [line 676](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:676), and [line 695](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:695). List/map values in domain, expected verdict, dependency ID, and reason ID also raise exceptions.

   **Required:** validate nested identifier and enum types before lookup or set membership. Expand the permanent malformed-candidate matrix beyond the three current cases.

4. **Medium — Three new or edited regressions do not provide the required protection.**

   - **Implicit domain:** [test line 3225](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:3225) copies the runtime receipt, creates a synthetic runtime dependency, and changes the observed receipt at line 3250. It does start with `runtime_authority_fixture()`, but does **not** use its actual compile receipt/dependency as requested. The entire test still passes when `_validate_dependency_bindings` is replaced in memory with a no-op. An independent auxiliary compile-receipt/dependency test correctly detects that disabled validator.
   - **Alias-only obligation:** [test line 3358](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:3358) hashes an `obligations` key instead of canonical `dependencies`. This negative already passes on rejected `f2d1f84c3` solely because of `authority semantic registry digest does not match registries`.
   - **Mixed cycle:** [test line 3382](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:3382) replaces B’s host without updating its existing occurrence spans. Its existing expression decodes to `e.transform A.plan\nle`, and its argument to `an\nle`. The new `tail-call` expression is `Fixture.transform A.plan`, but its copied sink still resolves to `Fixture.compile`.

   **Required:** use the actual compile fixture for the dependency-only regression; hash aliases canonically; preserve accurate host slices and sink identities in the mixed-cycle fixture. These are corrections to this tranche’s tests, separate from deferred pinned-source work.

The six original rejection cases were independently revisited:

| Original defect | Result at this checkpoint |
|---|---|
| Foreign argument using local runtime vector/hash | Rejected; legitimate inline qualified control accepted. All three runtime verdicts reject wrong hashes. Residual identity/content-reference defects remain above. |
| Duplicate dependencies and alias-only open obligations | Correctly rejected with coherent canonical digests; valid aliases accepted. |
| Mixed declared/inferred cycle | Correctly rejected using an independently rebuilt coherent fixture; acyclic control accepted. The rejected predecessor accepts that same cycle. |
| Legacy execution-kind open non-invocation closure | Classification accepted; artifact, analysis, and garbage evidence rejected. Closed-dependency observation bypass remains. |
| Mandatory spans | Missing, null, map/list, zero-width, Boolean-bound, and out-of-range negatives rejected. |
| Null expectation and occurrence-object candidates | Structured errors through `validate_document` and both CLIs. Adjacent nested-field exceptions remain. |

Verification completed:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 180 \
  make test-locked-surface-reconciliation-schema
# exit 0: 48 legacy + 69 schema tests; schema suite 21.430s

PYTHONDONTWRITEBYTECODE=1 timeout 420 python3 \
  /tmp/schema-v2-correction-probes.zklvug6x/run_graph_checkpoint_gate.py \
  --candidate-root /Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915 \
  --candidate-commit d10d866582deb9c6a73039804d2544a51c0bb9e1
# exit 0: graph 9, context 6, runtime 67, original full92; no mismatches
```

The independent evidence matrix passed **41 cases**, classification closure **3 cases**, and implicit-domain probes **2 cases**, each under a 60-second subprocess bound. These passing gates do not cover the new failures.

Reproducible public-path probes and detailed results are retained in [the independent evidence directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d10-independent-kubpzmxs), including [probe_cli.py](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d10-independent-kubpzmxs/probe_cli.py), [CLI results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d10-independent-kubpzmxs/cli-results.json), and [test-quality results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-d10-independent-kubpzmxs/test-quality-results.json). CLI probes use temporary Git enrollments and change only the catalog hash constant to admit those fixture roots. They do not replace loaders or audits. Every audited candidate ledger remained byte-identical.

Both `git diff --check` commands passed, including the exact reviewed range. `git status --short --untracked-files=all` is empty; HEAD remains the exact reviewed commit. No checkout file or commit changed.

Constructor/direct-proof, pinned-source, migration-conflict, permanent full92, and final acceptance work remain explicitly deferred. Those omissions are not grounds for this rejection. **This review does not authorize merging or accept the overall schema.**
