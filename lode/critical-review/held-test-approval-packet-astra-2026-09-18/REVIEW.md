**REVISE the packet before bundle approval. The eight narrow test repairs are
justified, but the packet overstates semantic preservation and mislabels part
of its evidence. No held change was applied.**

Reviewed `HELD-TEST-APPROVAL-PACKET-2026-09-18.md`, SHA-256
`58ecf9ca006a1f16324bd9c523e51923890cfcb3b0a894d43ce86f7ef98e5cdc`,
in `lode/language-family/locked-surface-migration-2026-09-14/`.
Read all eight cited test files, their relevant production seams, each cited
review and retained failure evidence. Applicable agent instructions were read;
no further applicable `CONTEXT.md` was found. The shared-schema worktree's
agent file is byte-identical to the controller file already read.

**Required packet corrections**

1. Replace the introduction's claim that every change “keeps the semantic
   assertion” and merely repairs access to a seam. H-KARDA-01 corrects the
   selected declaration from an outer value to an instance variable.
   H-CARDALOG-03 changes the expected verdict for `echo %{test}` from refusal
   to acceptance with an exact binding assertion. Both are justified semantic
   oracle corrections, explicitly subject to approval, rather than only
   setup/selector repairs. Suggested replacement:

   > This packet proposes eight bounded test repairs. Most repair stale
   > fixture metadata, schema fields, mocks or command selectors. H-KARDA-01
   > and the `echo %{test}` part of H-CARDALOG-03 correct semantic expectations
   > shown wrong by the cited evidence. No production validation is weakened.

2. Scope the CardaLog counts accurately. The retained `held-tests.json` has
   **11/20 current and 21/21 proposed functions for H-CARDALOG-01 through
   H-CARDALOG-04 only**. It contains no `r7a22_red_tests.py` entry.
   H-CARDALOG-05 is separate: the cited review records three of four current
   functions passing and all four passing with its positive fixture repair.
   Its newly requested repeated-env negative is not included in either count.
   Do not describe 21/21 as evidence for the entire five-file proposal, or
   claim the new negative has already run. Across the recorded existing
   functions, those figures amount to 14/24 current and 25/25 repaired;
   adding the distinct negative would require a newly measured 26th function.

3. Correct H-CARDALOG-03's span/signature explanation. The original `start`/
   `end` values are already **57:73 and 79:86**, and the fixture is ASCII.
   The failed equality is missing `source_span` and `coordinate_system`
   fields, not a character-to-byte conversion. Likewise, the old two-argument
   reconstruction call is accepted by the Python signature but raises
   `ValueError('authenticated Git authority is required for Dune reconstruction')`.
   Say “missing exact-byte metadata and required authority argument,” rather
   than implying unsupported call arity or wrong original offsets.

4. Pin the application scope. The short CardaLog/Karda/AdaBasic filenames are
   meaningful only within their respective lane repositories. Add the
   snapshot table below, or bind the packet to this report. For H-CARDALOG-03
   and H-CARDALOG-04, “the reviewed proposal” must mean exactly the displayed
   diff in section 6 of the R7a22 review, SHA-256
   `8cbf109e396d8b7f97ca71a723134133e671ff60c2198c9ef5d4e659deac641e`.
   Include that diff directly or cite this immutable content identity. A
   successor worktree may apply it only after checking the original test
   bytes; drift requires a new concrete comparison. Do not reconstruct a
   broader patch from the prose summary.

For H-CARDALOG-05, make the additional negative concrete: keep its original
two-env bytes, call `_audit(module, "src/dune", data)` separately for both
`support_manifest` and `dune_checker`, and require exactly
`ValueError("Dune env stanza appears more than once")` on each path. Acceptance
or a different exception fails that negative. The existing repaired positive
keeps all three effect-order and value assertions. This addition is within
the packet's stated scope, but still needs application and execution after
approval.

**Per-item review**

| ID | Exact unchanged failure / evidence | Before → after and scope decision |
| --- | --- | --- |
| H-CABOL-01 | Fresh named test fails only with `host physical-host physical span is not the exact host boundary`. Fixture changes from 10 to 38 bytes but retains `[0,10]`. Retained review checks show both schema and reconciliation return `[]` after the one metadata repair. | Add only the physical `span = [0,len(host_bytes)]` update immediately after content replacement. Distinct empty source IDs, nonempty argument/expression spans, both assertions and digest refresh remain. Justified fixture repair; no schema relaxation. |
| H-CARDALOG-01 | Fresh dry-run assertion sees one `timeout 120 env CARDALOG_CANDIDATE_REPO=... CARDALOG_CANDIDATE_COMMIT=... python3 validate_foundation.py --repo ... --candidate-repo ...` line. | Replace only the stale command prefix and add the two stated substring checks. Retains the single dry-run line and 120-second prefix. This is command-shape coverage, not proof of authenticated execution or the correctness of authority values. |
| H-CARDALOG-02 | Fresh function raises `ValueError('unknown Dune field modules for rule')`. | Preserve the illegal rule as an explicit negative; use the legal alias/action rule for the positive nonowner assertion. Other ordered-set and ownership assertions remain. No permission to accept illegal rule fields. |
| H-CARDALOG-03 | Fresh functions report exact-dictionary `AssertionError`; `R7a14 invalid template accepted: b'(test (name smoke) (action (echo %{test})))'`; `unknown Dune field deps for library`; and missing authenticated Git authority. | Add exact metadata; move only the legal echo case to the specified positive binding test; remove only the illegal **library** deps field, retaining the separate **rule** deps field; pass the authority argument twice; extend support paths by exactly `dune`, `src/dune`, `test/dune`. The 171-row, derived-unit, physical-scope and mutation assertions remain. Justified changes; echo is an oracle correction. |
| H-CARDALOG-04 | Current archived mock runs raise `TimeoutExpired(['python3', 'phase.py'], 120)` and `AttributeError("'NoneType' object has no attribute 'splitlines'")`; the fresh Make assertion fails. The phase-budget assertion still passes. | Change only the mocks to the reviewed `Popen`/poll/wait/clock controls, mock ownership cleanup, add one cleanup and wait assertion per case, and update the exact Make string. Timeout status 124, nonzero status 7, diagnostics, 120/300/60 phase budgets and 420 Make budget remain. Unit cleanup delegation is tested; real descendant cleanup is not established by these mocks. |
| H-CARDALOG-05 | Fresh positive raises `ValueError('Dune env stanza appears more than once')`. | Put dev/release profiles in one env stanza; keep both empty flag spellings and exact effects. Add the distinct original-input negative described above. No grammar weakening. |
| H-KARDA-01 | Retained exact test fails at `binding_decl_id == outer['id']`. Native typed tree uses `Texp_instvar`; the compiled fixture prints `2`, whereas the outer value returns `1`. Current test, producer and semantic source match the reviewed copy byte-for-byte. | Change only the selected declaration kind from `value` to `instance-variable`; keep the name filter and exact identity assertion. Justified semantic oracle correction. The existing function/local-variable names may remain misleading, but their rename is outside this approval diff. |
| H-ADABASIC-01 | Fresh named test raises `StopIteration` at the old generic literal selector, before either mutation. The verified frozen producer emits `binding-pattern-literal`. The prior independent review separately verified both refusal controls. | Change only the node-kind selector. Retain the string-discriminator filter, exact node-ID matching, both deletions, content hash recomputation and both refusal assertions. Do not accept both node kinds or weaken producer validation. |

R7a14's support-positive comparison still invokes checker reconstruction on
both sides. The packet correctly states that this does not establish independent
producer acceptance. Its existing synthetic comparison controls likewise remain
limited comparison tests. These repairs do not resolve the separately rejected
CardaLog, Karda or AdaBasic production semantics.

**Exact inspected snapshots and original test bytes**

All four worktrees are clean. Each test below matches its `HEAD` blob.

| Lane root | Commit |
| --- | --- |
| `/Users/angerman/Projects/zw3rk/cabol-shared-schema-r19-luna` | `51907d7782e74b1e1fc346c3d26fa30f7d70faea` |
| `/tmp/cabol-cardalog-stage0-r7a23-luna` | `7aa03f53621601c479ca132aef2f7b0546cb04fb` |
| `/Users/angerman/Projects/zw3rk/cabol-karda-stage0-r22-luna` | `a05c75238faa99aa93988b02af6aaad7060ebc14` |
| `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice40-luna` | `f9d950bbdbe36f479b4cdda5e94adcb0460820f7` |

| ID / lane-relative file | Original SHA-256 |
| --- | --- |
| CABOL / `scripts/test/family/test_locked_surface_occurrence_schema.py` | `3c0420c8b17947e65e92523d1e9cfd92db1bf1783e444ed1f750bdbd94a62ea3` |
| CardaLog / `r7a6_red_tests.py` | `7e65e343623da1f03f39874b8702ffc863f5f4259d0bb5efce6900a24f2ae5dc` |
| CardaLog / `r7a9_red_tests.py` | `5fe390ab078812aeb95b6959e6c18e8722a6b29a6eab09d043aa80b17b977896` |
| CardaLog / `r7a14_red_tests.py` | `d45b4a3cbd4134eccbc222ac6fe8313283bfc61f34c1fef260fd2bd92bd92e9f` |
| CardaLog / `test_harness_budgets.py` | `4c815fb61c38b0fd9625a70eaa7ad5ac6d5b7ab5f33fc14df33f20447ff02ffc` |
| CardaLog / `r7a22_red_tests.py` | `ce9497c767311d948779c6d460d1f93b331c09e71c7d9066366bec8db5a94723` |
| Karda / `test_r14_red.py` | `af834ecde709637a1862d58451dca45b20ef435bd9e8824e9e56afe096c4a18e` |
| AdaBasic / `fixtures/test_slice39.py` | `fb77e3be852404215351cf0038d38dc1fc5ad3240fc59befc2e391f78a51af11` |

**Focused verification and limits**

Fresh checks ran serially with no patches, in the cited worktrees:

- CABOL: `timeout 15s python3 -B scripts/test/family/test_locked_surface_occurrence_schema.py OccurrenceSchemaV2Test.test_two_occurrences_use_distinct_outcome_records_and_empty_inputs`.
  Exit 1; one assertion failure, zero errors; 0.005 s unittest time.
- CardaLog: `timeout 25s python3 -B -` imported the unchanged modules and
  directly invoked the nine functions identified in the per-item table:
  the verify function, R7a9 ownership function, four failing R7a14 functions,
  phase-budget and Make-budget functions, and the R7a22 empty-flags function.
  One pass and eight independently retained failures; observation driver
  exit 0 in 0.926 s. No proposal code was executed.
- AdaBasic: `timeout 20s python3 -B -` first checked the inventory executable's
  SHA-256 against the cited review (`784b4369d06278c74337a7c351fe8bfb8376ce798fe5794e96dec1cd4294dd59`),
  then ran only `fixtures.test_slice39.Slice39VariantContract.test_erased_literal_discriminator_and_local_alias_refuse_at_wire`
  through unittest. Exit 1; one `StopIteration`, zero assertion failures;
  0.339 s unittest time.

The CardaLog command's exact stdin body was:

```python
import importlib, json, time
cases={
'r7a6_red_tests':['test_verify_is_read_only_target'],
'r7a9_red_tests':['test_dune_fields_are_structural_and_ownership_is_kind_gated'],
'r7a14_red_tests':['test_authenticated_test_and_dependency_templates_are_structural','test_templates_in_ownership_or_ordinary_rule_are_refused','test_dep_does_not_create_module_ownership','test_pinned_support_and_copy_slice_stays_outside_physical_scope'],
'test_harness_budgets':['test_phase_budgets_are_explicit_and_distinct','test_make_test_has_finite_headroom_budget'],
'r7a22_red_tests':['test_legal_empty_flags_and_subdirs_are_identical_and_ordered'],
}
for module,names in cases.items():
 m=importlib.import_module(module)
 for name in names:
  start=time.monotonic()
  try:
   getattr(m,name)()
   result='pass'
  except Exception as e: result=repr(e)
  print(json.dumps({'file':module+'.py','test':name,'result':result,'elapsed':round(time.monotonic()-start,3)}),flush=True)
```

The AdaBasic command's exact stdin body was:

```python
import hashlib,unittest
from pathlib import Path
p=Path('bin/ast_inventory.exe')
assert hashlib.sha256(p.read_bytes()).hexdigest()=='784b4369d06278c74337a7c351fe8bfb8376ce798fe5794e96dec1cd4294dd59'
suite=unittest.defaultTestLoader.loadTestsFromName('fixtures.test_slice39.Slice39VariantContract.test_erased_literal_discriminator_and_local_alias_refuse_at_wire')
result=unittest.TextTestRunner(verbosity=2).run(suite)
raise SystemExit(not result.wasSuccessful())
```

For the two obsolete CardaLog process mocks, used their exact retained
`held-tests.json` failures rather than launch real children through mocks that
no longer intercept `Popen`. Current test and harness bytes match the reviewed
copy. For Karda, read `r14-results.json` and `focused-results.json` and verified
current test/producer/semantic bytes against that reviewed copy. Its normal
inspection helper rebuilds and replaces lane build outputs, so no redundant
candidate-mutating rerun was made for this read-only packet review.

The archived proposal passes are historical evidence, clearly separated from
the fresh unchanged-test failures above. No proposed test was modified in
memory or on disk during this review. No full suite, compiler build, production
generation, heavyweight gate, integration or push ran. Only this controller
review is committed; the packet and unrelated controller changes are preserved.
