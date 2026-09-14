# Karda Stage 0 census R8 — independent Astra acceptance review

**REJECT.** R8 is a reproducible raw physical application inventory with incomplete and false semantic records. It is not a complete Stage 0 census. The 384 blocking analysis gaps cannot be accepted as allowed open dependencies, and important omissions are not represented by gaps at all.

Authority: repository design/work order `lode/critical-review/karda-stage0-census-r8-design-astra-2026-09-15/REVIEW.md`; source pin `e6827f7ef3aca40b685f08f7de10c36af280540e`.

Reviewed candidate: `/tmp/cabol-karda-stage0-r8.YO3Jzf`. Read-only snapshot: `candidate/`. No repository files or original candidate files were edited. No writer was contacted. `final-immutability.json` confirms no candidate drift.

## Verified improvements

- All 206 physical scope rows, modes, blob IDs, byte counts, and SHA-256 values match pinned Git. The scope has no dependency on the dirty ledger.
- An independent compiler-libs parser/traversal enumerated 38,208 physical applications across 122 implementations and 36 interfaces. Their exact byte-span multiset matches R8's raw physical inventory.
- Two independently extracted pinned archives produced byte-identical census and scope artifacts. One had its migration ledger removed; the other had invalid ledger contents. Both candidate validations exited 0.
- Located-client inputs at lines 47/52/56/66 have the correct exact bytes, including the empty string, `TABLE t\n`, and both direct split strings. The nested bad-source strings have correct lengths 103 and 99.

## Acceptance blockers

1. **Purposes and outcomes are invented from letters.** `candidate/census_main.ml:37` classifies any source containing the individual letters m, i, and n as minting. The locked FC01 Karda fixture and the FC01 claim/port are therefore labelled minting. At line 43, preceding host text containing r plus a/f plus s/e makes a call an asserted parse/check refusal. All 31 embedded instances have this refusal classification. A paired source probe changes only a preceding `(* r a s *)` comment and changes the reported outcome from not-observed to asserted-refusal. There is no assertion/control-flow implementation.

2. **Known finite programs remain missing, often without a gap.** The MODE calls at pinned `test/karda/test_karda.ml:5330,5341,5351` and local `src` call at 5370 are ordinary_host_operation, with no source instance and no gap. GEN5 wrapper callers at 183/190/197 likewise have no instance or gap. GEN3, GEN5, GEN7, GEN10, and GEN11 have no program instances at all. Known literal bindings, such as GEN3's refusal fixtures, GEN10's tautology and prefixed tautology, and the located client's `ok_src`, are among the 384 generic gaps. GEN10's three finite unknown-purpose calls are classified as assertion_operation and have no source instances. GEN11's concrete builder call and typed-product consumers are inventoried syntactically but lack their required program/product/dependency/assertion edges.

3. **Module resolution and source flow are unimplemented.** The AST partition and route mapper use string prefixes/suffixes. `scope_resolution.ml`, `value_flow.ml`, `source_recipes.ml`, and `outcome_flow.ml` are not consumed by the census logic. Dune is never parsed as Dune; interface syntax is parsed and discarded. A local identity function named compile_auto and an alias to CardaLog Surface are both falsely mapped to cabol.karda/Surface.compile_auto. Ten of seventeen positive source-equivalence probes lose their source instances: value aliases, local source bindings, partial application, pipelines, @@, wrappers, String.concat, Printf builders, parameterized builders, and optional defaults. String.make also fails. The String.concat/String.make evaluator patterns incorrectly expect Longident.Lident dotted names, and scalar integer/character replay is absent.

4. **Installed-client application records are fabricated.** `finalize_census.py:9` extracts only two hardcoded binding names using regex/Python string decoding. It does not parse the virtual OCaml host. At line 51 it fabricates Pexp_apply records at offsets 4279 and 5491, which point into literal definitions rather than calls. The real client has 93 applications, including nine Surface/Narrowing/Script_argument calls; R8 supplies two invented applications. It assigns split refusal, although the pinned client requires both splits to succeed and compilation to raise Invalid_argument. Of 19 claimed virtual installed clients, 17 come from documentation attributes/comments, selected by a 1000-byte string-length threshold. No write/compiler-invocation flow proves them to be installed clients.

5. **Dependency and identity closure is absent.** There are only 31 runtime dependency records, corresponding to reconstructed direct sources. There are no actual typed-product producers/projections, source definitions, or assertion records. The support set is 72 other family-contract files, not the shared module/Dune dependency closure. `finalize_census.py:33` creates file edges by matching a basename anywhere in host text: one port.karda mention gives `test_fc05_dispatch.ml` edges to every family port. IDs do not model distinct consumer versus instance namespaces or calling contexts; consumer_id equals instance_id. No adapter or successful projection to the accepted shared reconciliation checker is supplied.

6. **Validation accepts coherent false evidence and deletion.** Across 24 executed mutation variants, 22 returned exit 0. All reports had recomputed internal content hashes. Accepted attacks include fabricated file bytes, fabricated embedded bytes with all matching literal records and instance references updated, invented assertion evidence, invented nested callee identity, false purpose, removed definitions/recipes, removed consumers/assertions, removed dependencies/support/files, copied embedded scope rows, invented support files, invalid product producers/projections, changed argument/default metadata, and inverted failure-branch evidence. A stronger deletion retains only the 29 physical applications needed by the reported instances, removes all 384 gaps, updates counts, and still passes. The mandatory 103/99-byte checks reject one unrefined callee mutation and complete instance deletion; they do not prove the missing semantic closure.

## Required R7 mutation adaptations

All eleven attack categories were exercised or explicitly accounted for. GEN11 has no baseline instance to mutate; that absence is already a required-regression failure. A follow-up supplies a false proposing-purpose instance at an actual GEN11 application and is accepted. R8's opens list is already empty; deleting all 384 blocking gaps is accepted. The invented nested callee passes when its canonical route is retained, which preserves the validator's two mandatory size/route sentinels. Replacing the report's 206 embedded scope rows with copies of one row passes despite the separately supplied frozen scope remaining unchanged. Complete deletion of all program instances is rejected.

## Shared checker

`PYTHONDONTWRITEBYTECODE=1 python3 scripts/test/family/test_locked_surface_migration_ledger.py`: 47 tests passed. No projection tool is supplied in R8. A direct reconciliation-schema probe returns 212 errors, including missing sink registry, resolutions, classifications, outcomes, and program links. This is a format/semantic-information gap in the candidate, not a regression in the accepted shared checker; an accepted projection would require information R8 does not derive.

## Commands and retained evidence

Run from `/tmp/karda-r8-astra-review.evDf6S` unless specified:

```sh
timeout 60 make -C candidate build
timeout 60 ocamlfind ocamlc -package compiler-libs.common,yojson -linkpkg -o independent_ast independent_ast.ml
timeout 60 ./independent_ast /tmp/cabol-karda-stage0-r8.YO3Jzf/source paths > independent-ast.jsonl
PYTHONDONTWRITEBYTECODE=1 timeout 240 python3 audit.py > audit.log 2>&1
PYTHONDONTWRITEBYTECODE=1 timeout 240 python3 reproduce.py > reproduction.log 2>&1
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 transformations.py > transformation.log 2>&1
PYTHONDONTWRITEBYTECODE=1 timeout 120 python3 followup_probes.py > followup-probes.log 2>&1
PYTHONDONTWRITEBYTECODE=1 timeout 90 python3 coherent_probes.py > coherent-probes.log 2>&1
```

All commands completed within their bounds. Candidate build had duplicate-Digestif-interface warnings. The independent helper's initial local compilation encountered an OCaml name-shadowing error; the helper was corrected before collecting evidence. Each candidate validator invocation had its own 60-second subprocess bound. The two archive reproductions retain exact generation and validation argv, exits, and logs in `reproduction-results.json` and their archive directories. The review harnesses exit 0 after retaining findings; this does not mean candidate acceptance.

Primary evidence: `scope-audit.json`, `application-audit.json`, `regression-audit.json`, `gap-audit.json`, `mutation-results.json`, `followup-mutation-results.json`, `coherent-mutation-results.json`, `transformation-results.json`, `reproduction-results.json`, `shared-checker-projection.json`, and `shared-checker-tests.log`.

Artifact SHA-256:

- census.json: `b3f7c4b4047672059d16a4bbcd7c0e174775695f600fb908dc2bd7e8368a3049`
- scope.json: `aa9542d8340c953a99279dc676ea4c72b72c8e3825c188176062961049c3351b`
- fully coherent fabricated-byte mutant: `815290242f9b6ca5bde3c47e0d3d740a993c0f5acbccee59611f3a01e783d783`
- coherent application/gap deletion mutant: `81d227053713e5fdbe4463a3758aa790effa26c360384c8d17b3cb5079e39883`

The original candidate and existing migration-ledger dirt remain untouched. No heavyweight frontend builds ran.
