# Publication candidates: deterministic map-only delta, acceptance pending

Final source: f7c6e047e6c42c86daef2795158a3109ce7a8f8e. Installed/copied CABOL SHA256: 09848eedddeffedde49b9ee31311ee62a2399105a462cb0a947aa81bf3fba27c. Source/CLI/baseline guards passed. Generations used exclusive archives and copied native executable bytes, with identical authored source/output/config strings. No final-tree writes, builds, API changes, assertion changes, provider calls, or accepted metadata changes occurred.

## Exact executions and results

Both commands exited0:

```
timeout --kill-after=30s 900s python3 -B /private/tmp/cabol-completion-20260908/final-publication-candidates-prep/run-candidates.py --execute --generation a
timeout --kill-after=30s 900s python3 -B /private/tmp/cabol-completion-20260908/final-publication-candidates-prep/run-candidates.py --execute --generation b
```

Each generation completed169/169 CLI calls, sequentially, with unchanged60-second per-call bounds. No timeout/failure occurred. Exact argv/cwd/exit/elapsed/output sizes and hashes are in each generation's `results.json`; raw `<id>.stdout`/`.stderr` are retained. Sum of per-call elapsed times was12.235222/11.631820 seconds; this excludes archive/setup time and is not a performance comparison.

All338 A/B UPLC/map byte comparisons match without normalization. Every one of169 UPLC outputs also equals its tracked baseline and, where applicable, immutable golden. All169 distinct maps pass strict JSON parsing, exact `file == -o` identity, original physical byte-position checks and generated-position checks. No generated coordinate, segment count, or source-array changes occur in changed maps.

## Exact proposed tracked delta

- 83 example `.uplc.map` files.
- 82 golden-fixture candidate `.uplc.map` files: compact/pretty for41 fixtures.
- 82 corresponding immutable `.uplc.map.golden` files.
- 0 UPLC changes,0 source changes,0 test assertion changes,0 other metadata changes.

`minimal_test` and `tiny` golden fixtures remain identical in both layouts. Changed map fields are mappings only for143 tracked files, and mappings plus names for104 files. Counting unique generated maps avoids duplicated golden peers:165 changed maps, of which70 change names. The exact247-file old/new hashes, sizes, source/config argv and changed JSON fields are in `delta.json`. Total tracked bytes across proposed files:3,407,793→3,396,044; no ceiling is changed or performance benefit inferred.

UNAPPLIED `PROPOSED-PUBLICATION-MAPS.patch` SHA256:
`20ae95d73ba0f6b52aab3272ca27a777494d7da6276eb24d27eb8a5c167a9292`.
Size6,568,884 bytes. `git apply --check` exited0 against a separate untouched f7 archive. It has not been applied to any tree.

The first patch serialization omitted Git's no-final-newline marker for map files and failed apply-check. Its bytes and exact failure are preserved as `REJECTED-PATCH-SERIALIZATION.patch` / `patch-apply-check-first-failure.json`. The corrected patch above preserves the actual no-newline bytes; candidate contents did not change. Earlier patch SHA6f92e4d8 is superseded and must not be approved/applied.

## Raw provenance findings and remaining review boundary

`map-origin-analysis.json` retains the full multiset of removed/added `(source,line,column,name)` tuples for every changed comparison, with name-set changes and position-validation results. These changes concern original source/name attribution, not generated layout.

Concrete example, coordinates below are zero-based as in raw Source Map v3: always_accept's CONTRACT_TRANSACTION occurrence moves22:7→12:10 (authored declaration on line13). SCRIPT_INFO and unConstrData attribution move17:10→22:7 (SCRIPT-INFO declaration line18 to MAIN-LOGIC line23). The source file, executable UPLC and generated coordinates are unchanged. These precise occurrence-attribution decisions require source-aware independent review; valid positions alone do not establish correct ownership.

Name-set examples: `examples/aiken/nft_minting.uplc.map` removes WS-COUNT and adds0; several arithmetic examples remove COMPUTE. These are preserved raw attribution changes, not normalized away. Three old example maps failed physical origin checks, while their new maps pass: bonding_curve_sale153:55 exceeded line length54; lending_position152:52 exceeded51; linear_vesting68:43 pointed to whitespace. New maps all pass, but this positional improvement does not authorize the entire delta.

The unchanged audit was run from generation A's tree:
`python3 -B scripts/check_golden_sourcemap_candidates.py --root test/golden/sourcemaps --require-changes`
Exit1, exact first failure:
`source-map candidate audit: FAIL: test/golden/sourcemaps/always_accept/always_accept.pretty.uplc.map: original source/name provenance differs from the exact physical-source repair (missing=4, unexpected=4)`.

The historical narrow audit permits only preserved provenance and two exact COPY/REPLACE repairs. New occurrence attribution exceeds that scope. Do not weaken its assertions or silently treat this failure as acceptance. Controller must obtain independent source-aware review of this exact proposed delta and an exact supervisor decision; any needed audit adaptation is a separate reviewed proposal. No new .golden or map bytes have been accepted.

No Flat/CBOR/cost generation occurred. Existing unavailable Flat, Uncosted and finite limits remain unchanged. The heavy generation slot was released immediately after B; all remaining work was read-only analysis/scratch proposal preparation.
