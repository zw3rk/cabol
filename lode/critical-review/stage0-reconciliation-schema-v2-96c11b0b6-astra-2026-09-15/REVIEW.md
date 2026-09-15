**REJECT — correction checkpoint only.**

Reviewed exact range `8cfdb4d085171523914d246682b2878901b1f87d..96c11b0b611bf5362470b62d1be21908febd5e1c`, the resulting tree, applicable instructions, goal, and preserved reviews. Only the two assigned schema/test files changed.

**Medium — adjacent malformed authority fields still escape as Python exceptions.**

Coherent temporary enrollments reproduce:

| Malformed authority field | Public result | Schema line |
|---|---|---|
| `dependencies[0].kind = []` or `{}` | Loader and all three validation paths raise `TypeError` | [550](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:550) |
| `occurrences[0].row_id = []` or `{}` | Same | [1099](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:1099) |
| `occurrences[0].stages[0].id = []` or `{}` | Same | [513](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:513) |
| Argument `resolution.kind = []` or `{}` | Loader returns errors; all three validation paths raise `TypeError` | [328](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:328) |
| Runtime occurrence `sink_ref = []` or `{}` | Same | [890](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:890) |
| Runtime argument `product_ref = []` or `{}` | Same | [813](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:813) |
| `sources[0].local_id = []`, `{}`, or `null` | Loader returns errors; all three validation paths raise `AttributeError` | [412](/Users/angerman/Projects/zw3rk/cabol-stage0-ledger-v2-20260915/scripts/test/family/locked_surface_occurrence_schema.py:412) |

The three paths are `validate_document`, `--stage0-audit`, and `--audit`. The positive enrollment passes all paths. The broader identity sweep found **30 exceptions in 888 cases**.

Evidence: [public authority results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-96c-independent-6fy1nwch/adjacent-public-results.json), [public runtime results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-96c-independent-6fy1nwch/adjacent-runtime-public-results.json), and [identity sweep](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-96c-independent-6fy1nwch/adjacent-identity-sweep-results.json).

These probes recompute coherent fixture hashes and change only the catalog hash constant in memory to admit temporary Git roots. They do not demonstrate replacement of the production trust root. All candidate ledgers remained byte-identical during validation.

The concrete examples from the previous rejection are corrected:

- Malformed keyed-outcomes envelope schemas reject through all three public paths.
- Malformed observed dependency IDs reject. An owned matching dependency passes; missing and wrong-stage references reject.
- The previously reported host-kind, compile occurrence-reference, and product-producer examples return structured errors.
- Both revised regressions now fail when **only their intended comparison is removed**. The inherited-domain negative and independently selected non-classification observation negatives therefore provide meaningful protection. [Narrow mutation results](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-96c-independent-6fy1nwch/narrow-sensitivity-results.json)

The alias and mixed-cycle regressions remain sensitive, with coherent digests, source slices, and sink identities. I found no weakening of their semantic assertions.

Verification:

- `PYTHONDONTWRITEBYTECODE=1 timeout 180 make test-locked-surface-reconciliation-schema` — **exit 0; 48 legacy + 70 schema tests**, schema suite 28.396 seconds.
- Preserved runtime **372**, classification closure **16**, authority identifiers **60**, and evidence **41** — **zero mismatches or exceptions**.
- Runtime **67** with explicit canonical identities — **zero mismatches**.
- Inherited-domain auxiliary matrix **2/2** passed.
- Nested candidate matrix **480 cases**, no exceptions.
- Original public probes completed; expected positive and negative results held.

Reproducible commands and logs are retained in [the evidence directory](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-96c-independent-6fy1nwch). Exact preserved commands, bounds, and exits are in [preserved-commands.json](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/schema-v2-96c-independent-6fy1nwch/preserved-commands.json). Additional commands were:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 "$review_dir/probe_adjacent_public.py"
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 "$review_dir/probe_adjacent_runtime_public.py"
PYTHONDONTWRITEBYTECODE=1 timeout 60 python3 "$review_dir/probe_observed_dependency_public.py"
PYTHONDONTWRITEBYTECODE=1 timeout 45 python3 "$review_dir/probe_narrow_sensitivity.py"
PYTHONDONTWRITEBYTECODE=1 timeout 45 python3 "$review_dir/probe_adjacent_identity_sweep.py"
```

Here `review_dir` is the linked evidence directory. These collectors exited 0; their recorded exceptions remain failures. The first preserved checkpoint collector stopped while serializing an expected unittest failure. Only its scratch JSON serialization was repaired with `default=str`; the bounded retry completed. Original output is retained.

Fix the remaining type checks before dictionary/set operations and guard unresolved source records before dereferencing them. Add public-path negative controls with valid paired enrollments, then freeze a new candidate.

Both `git diff --check` commands passed. `git status --short --untracked-files=all` is empty. HEAD remains `96c11b0b611bf5362470b62d1be21908febd5e1c`; no checkout file or commit changed.

**Campaign build/test lease released.** Constructor/direct-proof, pinned-source semantics, migration-conflict, permanent full92, and final acceptance remain deferred. No overall schema claim or merge authorization is given.
