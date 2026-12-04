**REJECT H1** at `5d930a6c2ad85bf186b08524347cad8754a2d4e9`.

Reviewed `cdc2af17c432111a74c1f8992f7698ce3508adaa..5d930a6c2ad85bf186b08524347cad8754a2d4e9`, the frozen work order, design authority, original review, and checkpoint `5758d0aeb`. No repository edits were made. HEAD stayed exact and the worktree remained clean.

1. **P1 — The public checker still accepts malformed schemas.**  
   [source_bindings.ml:10](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/checker/source_bindings.ml:10) remains unchanged. Independent public `check` invocations returned **exit 0, `ok`** for:
   
   - An unknown root `complete` field.
   - An invented host schema.
   - Duplicate hosts or declarations.
   - An invented obligation kind.
   - A missing declaration `declared_type` field.

   These are original finding 7’s schema requirements, which belong to H1. Python-only validation does not close them.

2. **P1 — Python’s nested schema remains open and incompletely typed.**  
   [contract.py:306](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/contract.py:306) and [contract.py:353](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/contract.py:353) accept:
   
   - Missing `application.environment`, or `environment={"complete":true}`.
   - `expression={"complete":true}` inside a `needs_context` resolution.
   - `package={"complete":true}` inside a `source` declaration origin.
   - Nonhexadecimal occurrence IDs, declaration IDs and binding-group IDs.
   - Arbitrary obligation kinds.

   Variant validation uses a union of all variant fields instead of each constructor’s exact fields. Required fields and digest checks are inconsistent. Removing `declared_type` raises an unhandled `KeyError` in Python while the public checker accepts it.

3. **P1 — Reference integrity and source bounds are still incomplete.**  
   Independent mutations were accepted by **both** Python and the public checker:
   
   - An application node pointing to an absent structural path.
   - An orphan declaration `declared_type`.
   - A `needs_value.references` entry pointing to an absent ID.
   - A callee reference with the original path but an invented constructor.
   - An argument reference ending beyond the source’s byte length.
   - A duplicated child edge.

   [contract.py:336](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/contract.py:336) parses `declared_type` without checking membership. [contract.py:358](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/scripts/host_evidence/contract.py:358) checks application-node duplication without membership. Other references generally check only host/path keys, allowing their constructor/span facts to disagree with the referenced node. These are H1 schema defects, separate from H3’s independent source reconstruction.

4. **P1 — The required capability contracts remain largely descriptive.**  
   The new producer calls improve the old executable-existence tests. However, [test_host_evidence.py:256](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/test_host_evidence.py:256) retains 15 capability descriptions while only `scope_entry_exit` receives a generated executable contract.

   The negative matrix still contains descriptive strings; only application deletion has an executable mutation. `negative_patterns.ml` remains skipped. The future Dune test asks every fixture for the same generic `dune_context` constructor; it does not freeze ownership collision, private visibility, wrapper, flags or installed-client assertions.

   The application correction also turns `partial` into the full application `map ~f:direct [1]` and changes B’s expected single labelled argument to a full two-argument vector. That removes the designated partial-application control instead of preserving it with a valid fixture.

   H2/H3 may retain real implementation failures. H1 still needs executable, exact positive/negative contracts for those failures and the future C/D behavior.

5. **P2 — The remaining ordinary A failure is a faulty fixture expectation, not a producer defect.**  
   [test_host_evidence.py:244](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/test/family/host_evidence/test_host_evidence.py:244) expects `Pexp_object` from `classes_objects.ml`. The compiler’s independent parse tree contains **one `Pcl_structure` and zero `Pexp_object`**.

   A separate, compiler-valid control:
   
   ```ocaml
   let object_value = object method get = 0 end
   ```

   produces `Pexp_object` successfully. Add the actual object-expression fixture and retain the class control. Do not classify this failing assertion as unfinished H2 traversal.

6. **P2 — Restoring the Makefile removes `.PHONY` from every host-evidence target.**  
   The original `fd3924858` Makefile is preserved **byte-for-byte as a prefix**, including the unrelated golden declarations. Bare `make` again selects `help`. Those original finding 8 defects are fixed.

   However, the appended [host targets](/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915/Makefile:1046) have no `.PHONY` declaration. In a temporary copy, creating a file named `host-evidence-seal` makes `make -n host-evidence-seal` report **“is up to date”**, bypassing its intended failure. Add a separate `.PHONY` declaration for the named targets.

The TDD checkpoint is real but narrow. Replaying `5758d0aeb` with its own files produced **one ordinary failure and five expected failures**. Its schema test fails because the invented host schema is accepted. Independent comparison also confirms the key-order defect: the checkpoint accepts original key order but rejects canonical order as a duplicate node; the candidate accepts both. The candidate’s zero-width ghost-span, compiler-typing and projection-application controls pass.

The candidate A suite reports **one ordinary failure and three expected failures**. Application deletion is a reproduced H3 defect. Scope and Dune remain future work. Those expected failures do not establish the missing capability contracts, and the ordinary object failure must not be attributed to H2.

Verification used OCaml **5.3.0**, Dune **3.18.2**, and the existing standalone executable. The correction range changes no OCaml tool implementation; no fresh build or heavyweight gate was run.

| Command | Result |
|---|---|
| `timeout --kill-after=5s 120 python3 -B test/family/host_evidence/test_host_evidence.py -v` | Exit 1; 13 tests, 1 failure, 3 expected failures |
| `timeout --kill-after=5s 120 python3 -B test/family/host_evidence/test_host_evidence_b.py -v` | Exit 0; 4 tests |
| Focused A schema, ghost-span, projection and compiler-typing tests | Exit 0; 4 tests |
| `timeout --kill-after=5s 120 python3 -B /tmp/host-evidence-h1-astra-5d930a6c2-review/probe.py` | Exit 0; reproduced findings above, with 30-second subprocess bounds |
| `make -n` | Exit 0; selects `help` |
| `git diff --check cdc2af17c432111a74c1f8992f7698ce3508adaa..5d930a6c2` | Exit 0 |
| Final HEAD/status | Exact candidate; clean |

Evidence is retained in [the review directory](/tmp/host-evidence-h1-astra-5d930a6c2-review), including [probe.py](/tmp/host-evidence-h1-astra-5d930a6c2-review/probe.py), [mutation-results.json](/tmp/host-evidence-h1-astra-5d930a6c2-review/mutation-results.json), [probe-output.log](/tmp/host-evidence-h1-astra-5d930a6c2-review/probe-output.log), submitted reports, public-check logs, checkpoint replay, compiler parse tree and suite logs. All mutation checks preserved their submitted report bytes.

H1 remains partial. This review grants no A/B acceptance or progression to C–F.
