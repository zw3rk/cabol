**REJECT — constructor/direct-proof qualification remains incomplete. No later tranche may proceed.**

Candidate: `e3d06c38dab9042f0db2b14dfbfc5c25596ae8c5`.
Reviewed range: `6a7a180681c753c20078cd24215f36893d1d6674..e3d06c38dab9042f0db2b14dfbfc5c25596ae8c5`.
Worktree: `/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915`.
Evidence: `/tmp/schema-v2-e3-independent-vFop0u`.

The review read the applicable instructions, active locked-five-language goal, frozen constructor/direct-proof work order, accepted 6a review, and exact delta. No applicable CONTEXT.md exists along the reviewed paths. This decision concerns this tranche only.

1. **P1 — required field shapes admit malformed proofs or raise exceptions.** In `locked_surface_occurrence_schema.py:1239`, list/object producer kinds reach set membership and raise `TypeError`. The proof checks at lines 1244–1247 test presence without validating values; the constructor byte comparison at line 1292 runs only for strings. Consequently, `constructor=null` or `[]`, `owner=null` or `{}`, and `work_package=false` all receive zero errors/status through all seven public paths. Both malformed kind cases raise on all seven paths: 14 exceptions. Required string, identifier, hash, span, and inventory values need complete shape validation before use. Presence alone cannot establish proof ownership or exact expression text.

2. **P1 — constructor input provenance remains incomplete.** At lines 1310–1344, `arguments=[]` erases the known `0` input without nullary evidence. Keeping the literal argument but selecting `program-source`, adding an absent foreign authority, supplying a contradictory `source_id`, or moving its span onto the first `F` of the constructor all receive zero errors/status through all seven paths. The selected source, literal token span, identity aliases, and qualifier must remain exact. Constructor typed inputs must use the same enrolled namespace/type rules as ordinary occurrence inputs. This requires structural input bindings, not an interpreter or constructor-name whitelist.

3. **P1 — the complete graph omits constructor edges.** `_validate_context_graph` at lines 1536–1574 only associates ordinary occurrence producers with products. The new `direct_product_producers` map is populated but never consumed. The faithful cycle `A.direct -> A.plan -> B.foreign-plan -> A.direct` receives zero errors from direct context validation and the real catalog loader, starting from either authority. Its paired DAG control receives exactly zero errors on the same paths. The constructor expression is `Fixture.Box plan`, with matching source/host hashes, expression and input spans, proof, type, and output. Local graph checks see the constructor edge; the namespaced graph sees the qualified edges; neither sees the full cycle.

4. **P1 — output typing and exclusive provenance have holes.** The output checks at lines 1296–1309 never compare an enrolled output's declared type. Setting it to `Other` still passes all seven paths. At lines 1209–1218, `product.producer=null` alongside valid direct construction also passes because ordinary provenance is tested by string truth rather than presence and shape. Enforce the frozen exactly-one rule and compare every declared output type.

5. **P1 — permanent tests do not meet the frozen acceptance matrix.** The three new methods at `test_locked_surface_occurrence_schema.py:3593`, `:3640`, and `:3673` make 33 direct `validate_authority` calls and zero loader, document, audit, or CLI calls. They lack the required shape families, faithful nonempty constructor/sidecar chain, admitted nullary control, complete graph matrix, and fixed-catalog substitution coverage. Five of six narrow mutants survive: disabling constructor kind admission, argument containment, input type agreement, output-ID agreement, or proof owner/work-package presence. Only disabling constructor text/host agreement is killed. These mutants retain seals, hashes, pins, and unrelated predicates.

The old `direct-occurrence-proof-cycle` fixture at lines 1725–1742 was not repaired. Its broad rejection assertion passes after removing only graph edges incident to its `direct-plan` product. Remaining diagnostics are solely `product proof direct-proof producer must resolve in producers registry`. This is a demonstrated false-positive cycle regression, contrary to the frozen work order.

The exact historical C01–C10 and fifteen adjacent mutations now reject through all seven paths; all 175 negative path calls contain their intended diagnostic. Five valid controls pass all seven paths. A `language-sidecar` consuming its own output also rejects correctly on all seven paths. Fixed catalog pins reject unrepinned proof substitution through the loader and both CLI flags. These results preserve the production trust boundary; coherent malformed test enrollments do not demonstrate production catalog replacement.

The additional focused public collector records twelve false-accept cases on all seven paths, two exception cases on all seven paths, one correctly rejected sidecar cycle, and its valid control. All 336 public replay calls preserve scratch ledger bytes. Authority/catalog hashes, semantic digests, expected-document metadata, and receipt bytes remain coherent. The initial graph probe used unenrolled source paths and encountered unrelated census-row errors; its preserved `graph-results-initial.json` is not finding evidence. The corrected graph fixture uses known CABOL-owned physical paths and has zero such errors.

Red checkpoint `8ddcc242731a447202ee6bcb0c7d7694a2cb3c9f` was replayed from its exact test and schema Git bytes: three methods, 26 intended failures, zero exceptions. The same current methods pass. The full pure Make gate passes 48 legacy tests in 0.099s and 77 schema tests in 46.832s. Passing that gate does not resolve the independent findings above.

The next Luna correction remains confined to:

```
scripts/test/family/locked_surface_occurrence_schema.py
scripts/test/family/test_locked_surface_occurrence_schema.py
```

Use the existing frozen work order at `lode/critical-review/stage0-reconciliation-schema-v2-next-tranches-astra-2026-09-15/REVIEW.md`, with these bounded corrections:

1. Commit red tests for all findings, with the complete mandatory-value and span matrix. Reuse an actual temporary Git enrollment helper; run C01–C10, the fifteen adjacent cases, and representative shape/semantic families through all seven entry points. Assert intended diagnostics and exact zero-error controls; hash each scratch ledger before and after.
2. Implement typed mandatory fields, exact direct-provenance presence, output declared-type agreement, and faithful constructor input inventory. Preserve canonical local producer/proof resolution. Unsupported or unproved input/nullary constructions remain owned open dependencies. Add no compatibility adapter, interpreter, serializer, constructor whitelist, or candidate-selected trust mechanism.
3. Construct one complete namespaced provenance graph containing ordinary inputs, constructor/sidecar inputs, and declared dependencies, retaining every output per producer. Cover self, two-constructor, mixed ordinary/constructor, qualified, declared/inferred, multiple-output, valid-DAG, and same-local-ID controls. Repair the old direct-occurrence cycle fixture with a canonical producer and require a cycle diagnostic.
4. Retain five existing controls; add a faithful nonempty source/typed-input constructor/sidecar chain and a genuinely admitted nullary control. Preserve fixed-catalog substitution refusal separately from repinned malformed enrollments. Keep prior semantic assertions intact when repairing supporting fixtures.
5. Commit the green schema correction, run the three focused commands and existing bounded pure Make target under the controller lease, verify the two-file ACL and clean exact SHA, then stop edits for a fresh independent Astra review. That review must repeat narrow predicate sensitivity through each selected public path, including each CLI independently.

Exact executed bounded commands, from the candidate worktree, all exited 0 as collectors/gates:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 /tmp/schema-v2-e3-independent-vFop0u/prepare_and_run.py
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 /tmp/schema-v2-e3-independent-vFop0u/red_and_sensitivity.py
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 /tmp/schema-v2-e3-independent-vFop0u/graph_probe.py
PYTHONDONTWRITEBYTECODE=1 timeout 180 make test-locked-surface-reconciliation-schema
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 /tmp/schema-v2-e3-independent-vFop0u/old_cycle_sensitivity.py
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 /tmp/schema-v2-e3-independent-vFop0u/check_results.py
sha256sum -c /tmp/schema-v2-e3-independent-vFop0u/immutable-inputs.sha256
git diff --check 6a7a180681c753c20078cd24215f36893d1d6674..HEAD
git diff --check
git status --short --untracked-files=all
git rev-parse HEAD
git diff --name-only 6a7a180681c753c20078cd24215f36893d1d6674..HEAD
```

The graph collector ran first with the preserved initial fixture and then with corrected physical census paths. Collector exit 0 means results were collected, not that false acceptance passed qualification. Mutation outcomes and exact sources are retained alongside the logs.

The two-file ACL holds: 244 insertions and 36 deletions. Base ancestry and both diff checks pass. Final status is empty; HEAD remains the exact candidate. SHA-256 checks confirm schema, test, checker, and Makefile bytes stayed unchanged throughout review. No repository edit, commit, integration, push, deployment, Dune/Lean build, or production ledger generation occurred.

The campaign build/test lease is explicitly released. Pinned-source semantics, migration conflicts, permanent full92, final schema acceptance, integration, and global Stage 0 closure remain deferred. **No later tranche progression is authorized by this rejected checkpoint.**
