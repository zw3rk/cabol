**REJECT** the completed checkpoint at `f2d1f84c3d7d3f423db1424dcecc869511942fb7`.

I reviewed the 49-commit range from rejected predecessor `4e6e41fbe84ab244949efb8f2a5d6889fb54d110`, the resulting schema implementation, loader and CLI paths, migration tool, focused tests, Make target, catalog, and prior design/rejection reviews. No applicable `CONTEXT.md` exists along the reviewed paths.

**This satisfies the cleared-context, approximately 50-commit in-depth review requirement for this package. It does not accept the overall schema or authorize integration.**

The completed paths have six material defects:

1. **High — Qualified runtime inputs can use a different authority’s artifact evidence.**  
   [`locked_surface_occurrence_schema.py:730`](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:730) resolves runtime products by local ID in the current authority. Artifact and producer lookup also remain local; line 758 assigns the current authority’s namespace to the expected vector.

   Independently reproduced with two enrolled authorities containing different `compiled-plan` artifacts. The occurrence and receipt `input_identities` explicitly select `B.compiled-plan`, but final audit accepts a runtime vector naming the local `cabol-main.compiled-plan` and its different hash:

   ```text
   coherent-local-control []
   foreign-catalog-authority []
   foreign-arg-local-runtime-vector []
   actual-input {'namespace': 'B', 'kind': 'product', 'local_id': 'compiled-plan'}
   accepted-vector namespace=cabol-main
   accepted-vector sha256=3db5541536d16f052b3777ef858aaab2532d49207408f4a52708b29601defd95
   foreign-product-hash=a83406049086976dc2f5442565d978374e262e2a48e55e2dbcac3cf2756db4ad
   truthful-foreign-vector ['outcomes stage runtime runtime argument vector is not trusted']
   ```

   A related check at [line 247](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:247) validates `artifact_sha256` only for `runtime-rejection`. A coherent runtime-success receipt with `artifact_sha256 = "0" * 64` passes final audit.

   **Required correction:** resolve runtime products, sources, artifacts, producers, and output proofs through their full enrolled identities. Bind every supplied artifact hash for every supported runtime verdict. Add both local and qualified positive controls and wrong-namespace/wrong-content negatives.

2. **High — Dependency aliases and duplicate IDs erase open obligations.**  
   [`_records`:407](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:407) silently overwrites duplicate IDs. Dependency validation uses that map at line 431. Row closure builds another overwriting map at [line 1358](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1358).

   The accepted `obligations` alias participates in the semantic digest, but dependency validation and final closure read only `dependencies`. Both of these coherent malformed authorities pass the public loader and final CLI audit:

   - An open dependency followed by a closed dependency with the same ID.
   - An alias-only `obligations` registry containing an unused open analysis dependency.

   Actual temporary-Git results:

   ```text
   control loader_errors []
   control --stage0-audit exit 0
   control --audit exit 0

   alias-unused-open loader_errors []
   alias-unused-open --stage0-audit exit 0
   alias-unused-open --audit exit 0

   duplicate-open-then-closed loader_errors []
   duplicate-open-then-closed --stage0-audit exit 0
   duplicate-open-then-closed --audit exit 0
   ```

   **Required correction:** normalize supported aliases once, validate registry shape and every ID before building maps, and use the same canonical dependency registry throughout validation and closure. Reject duplicate/conflicting IDs; preserve every open obligation.

3. **High — A cycle combining declared and inferred product edges passes.**  
   Declared local dependencies enter only the local graph at [`locked_surface_occurrence_schema.py:1161`](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1161). The namespaced graph at [line 1320](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1320) adds inferred producer/argument edges but omits those declared dependencies.

   This complete cycle returns no validation errors:

   ```text
   A.plan → B.plan       inferred qualified argument
   B.plan → B.tail       declared local dependency
   B.tail → A.plan       inferred qualified argument

   acyclic-control []
   mixed-edge-cycle []
   ```

   The stronger probe retains explicit tail-call stages, predicate, owned execution dependency, updated host bytes, valid spans, and recomputed registry digest.

   **Required correction:** construct one namespaced graph containing all admitted provenance edges before checking cycles. Test cycles that alternate declared local and inferred foreign edges. This finding concerns ordinary occurrence-produced products, independently of the outstanding direct-construction work.

4. **High — Legacy execution-kind non-invocation closure accepts arbitrary evidence kinds.**  
   The new check at [`locked_surface_occurrence_schema.py:1410`](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1410) requires classification evidence only when the dependency itself has `kind: classification`. The supported legacy `kind: execution` route bypasses it. The observation check at [line 784](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:784) rejects only receipt evidence, leaving other kinds accepted.

   I independently verified the supervisor’s supplied case against the frozen module, recomputing evidence content and the semantic digest:

   ```text
   classification []
   artifact []
   analysis []
   garbage []
   ```

   These are final-audit results for the same non-invocation row with an open execution-kind dependency and row-local closure.

   **Required correction:** require classification evidence for every non-invocation classification observation and closure, including the intentional legacy execution-kind route. Preserve the valid legacy classification control.

5. **Medium — Null expression and argument spans pass final validation.**  
   [`_validate_spans`:840](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:840) skips `None`. Callers require only that the key exists, so explicit null bypasses the required source-location check.

   On the actual `runtime_authority_fixture()`:

   ```text
   expression-null []
   argument-span-null []
   ```

   **Required correction:** require each mandatory span to be an object with valid integer bounds. Distinguish optional absent spans from required expression/argument spans. Add missing, null, malformed, zero-width, and valid controls.

6. **Medium — Malformed candidate ledger values raise host exceptions through the public CLI.**  
   At [`locked_surface_occurrence_schema.py:572`](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:572), expectation fields are dereferenced before the object check. At [line 1472](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1472), occurrence values enter a set before their types are validated.

   With a fixed valid enrolled authority, changing only candidate ledger fields produces:

   ```text
   expectation-null --stage0-audit AttributeError 'NoneType' object has no attribute 'get'
   expectation-null --audit AttributeError 'NoneType' object has no attribute 'get'
   occurrence-object --stage0-audit TypeError unhashable type: 'dict'
   occurrence-object --audit TypeError unhashable type: 'dict'
   ```

   **Required correction:** validate nested shapes and identifier types before dereferencing or hashing them. Return structured rejection diagnostics through `validate_document`, Stage 0 audit, and final audit.

The supervisor’s test-quality concern is also valid. [`test_implicit_dependency_domain_binds_receipt_to_stage`:3205](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/test_locked_surface_occurrence_schema.py:3205) starts from `authority()`, whose physical host is `let x = 1`. Replace this new regression’s setup with the actual compile receipt, dependency, and returned row from `runtime_authority_fixture()`, preserving its positive and negative domain assertions. This does not substitute for the separately outstanding pinned real-source tranche.

The constructor/direct-proof, pinned real-source, migration-conflict, permanent full92, and final acceptance work remains explicitly outstanding. Those omissions are **not** the basis for this checkpoint rejection.

The trust-root boundary remains important: these probes do not show that a submitted ledger can replace the production catalog. Malformed-authority probes used separately controlled fixture enrollments with coherent hashes. Public CLI probes changed only the in-memory catalog path/hash to admit that temporary fixture root; they did not mock loaders, expected-document construction, or audits. Candidate-only malformed-ledger probes kept the authority fixed.

Verification:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 180 \
  make test-locked-surface-reconciliation-schema
# exit 0: 48 legacy tests + 64 schema tests passed
# schema suite: 19.765 seconds

git diff --check \
  4e6e41fbe84ab244949efb8f2a5d6889fb54d110 \
  f2d1f84c3d7d3f423db1424dcecc869511942fb7
# exit 0

git diff --check
# exit 0

git status --short --untracked-files=all
# exit 0, empty

git rev-parse HEAD
# f2d1f84c3d7d3f423db1424dcecc869511942fb7
```

The Make target, legacy test file, production catalog, and immutable CardaLog authority are unchanged across the reviewed range. No checkout file or commit was changed. Every temporary CLI ledger remained byte-identical after probing.

For reproducibility, this exact bounded command demonstrates the dependency laundering and candidate-shape failures independently of the public CLI fixture:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 - <<'PY'
import sys, copy, hashlib, json
sys.path.insert(0, 'scripts/test/family')
import test_locked_surface_occurrence_schema as t
s = t.schema

def seal(a):
    registries = {
        key: a.get(key, []) for key in (
            'hosts', 'sinks', 'occurrences', 'products', 'evidence',
            'outcome_obligations', 'sources', 'predicates', 'guards',
            'dependencies', 'reasons', 'content_registry', 'projections',
            'derivation_proofs', 'producers', 'product_proofs',
            'external_contracts', 'cross_authority_refs', 'artifacts'
        )
    }
    for primary, alias in [
        ('dependencies', 'obligations'), ('products', 'typed_products')
    ]:
        if primary not in a:
            registries[primary] = a.get(alias, [])
    raw = (
        json.dumps(registries, sort_keys=True, separators=(',', ':')) + '\n'
    ).encode()
    a['semantic_registry_sha256'] = hashlib.sha256(raw).hexdigest()

def check(label, fn):
    try:
        print(label, json.dumps(fn()))
    except Exception as ex:
        print(label, type(ex).__name__, str(ex))

a, row = t.runtime_authority_fixture()
check('baseline-final', lambda: s.audit_reconciliation(row, a, final=True))

for label, mutation in [
    ('expectation-null', lambda r:
        r['reconciliation']['outcomes']['occurrences']
         ['runtime-call']['stages'][0].update(expectation=None)),
    ('occurrence-object', lambda r:
        r['reconciliation'].update(occurrences=[{}])),
    ('evidence-ref-object', lambda r:
        r['reconciliation']['outcomes']['occurrences']
         ['runtime-call']['stages'][0]['observation']
         .update(evidence_refs=[{}]))
]:
    r = copy.deepcopy(row)
    mutation(r)
    check(label, lambda: s.audit_reconciliation(r, a, final=True))

b = copy.deepcopy(a)
b['dependencies'].insert(
    0, {**b['dependencies'][0], 'closure': 'open', 'evidence_refs': []}
)
seal(b)
check('duplicate-open-then-closed',
      lambda: s.audit_reconciliation(row, b, final=True))

b = copy.deepcopy(a)
b['obligations'] = b.pop('dependencies')
b['obligations'].append({
    **b['obligations'][0],
    'local_id': 'unused-analysis',
    'kind': 'analysis',
    'closure': 'open',
    'evidence_refs': []
})
seal(b)
check('alias-unused-open',
      lambda: s.audit_reconciliation(row, b, final=True))
PY
```

Its results include a valid final control, both false acceptances, both host exceptions, and a correctly rejected malformed evidence-reference control. Fix the six completed-path defects, retain these controls as permanent tests, and freeze a new checkpoint for fresh review.
