# Final family qualification producer — proposed bounded design

Read-only investigation at final source 33e070788278e87b6b47f7fd66416b512d15ea4b. This is a design for independent review, not approval, accepted evidence, or implemented behavior. No tracked edits or compiler/full-gate runs were made.

## Verified gaps

1. `test/family/emit_cell_evidence.ml` emits real library/reference-evaluator machine observations (53 source records currently). Its optional first positional argument sets its output destination; default is tracked `test/family/cell_evidence.json`. It never signs reviews. These observations do not substitute for installed D123 artifacts or establish identity to them.
2. `test/family/emit_l4_facts.ml` is still the disabled synthetic emitter. Its first positional argument selects INPUT evidence only; review and overlay outputs are hardwired. Never set `CABOL_ALLOW_SYNTHETIC_L4_EMISSION` or reuse its fabricated construction.
3. Corrected `test/family/live_d123_composition_seam.ml` seals actual D2 snapshots and retained observations with public R2/R3/R4/D3 APIs. `test_live_d123_composition.ml` performs actual D3 publication/validation and R5 pairing. It only exports ignored `test/family/d123_live_roots.json` (schema `cabol.family.d123-live-roots/1`) and `d123_candidate_install.json`, plus temporary retained workspaces when `CABOL_D123_KEEP_OUTPUTS=1`. It does not export a usable final L4 overlay or review proposal. Hash-only roots cannot reconstruct accepted typed evidence.
4. `scripts/test/family/check_family_contract_coverage.py`: `promotion_rows` / `derive_level` look up reviews by selected source stem. `load_l4_facts_overlay` requires declared implementation keys; `check_review_ledger_overlay` directly compares source keys to overlay keys. The empty overlay hides 28/40 key mismatches. Example: declared `FC00/PasCard/always-accept` uses source review `FC00/PasCard/port`. This needs an explicit manifest-owned join, not duplicate review entries.

## Exact review mapping

`route-review-mapping.json` contains all 40 declared keys, every source binding/role, selected evidence/source-review keys, current file SHA256 and domain-separated source root. Exactly 11 routes have no legacy review entry:

- Karda FC00: `FC00-always-accept/karda/port.karda`.
- All four FC01 `port` routes: `FC01-vesting/{pascard/port.pascard,adabasic/port.abas,karda/port.karda,cardalog/port.clog}`.
- All four FC05 routes: `FC05-vault-claim-cancel/{pascard/vault.pascard,adabasic/port.abas,karda/port.karda,cardalog/dispatch.clog}`.
- AdaBasic/CardaLog FC06: `FC06-htlc-hashlock/{adabasic/port.abas,cardalog/dispatch.clog}`.

All paths above are under `examples/family/contracts/`. The other 29 have obsolete review/root evidence. The ledger has 36 historical entries; none contains all semantic_root, semantic_execution_root and abi_execution_root. Current AdaBasic completion/bounds, PasCard B05/RB/structural, Karda R2/artifact application, and CardaLog R2/config reviews approve bounded source/test ranges. They do not sign final per-route execution/artifact roots. Final source-composition review is a separate active prerequisite. Do not label only the 11 as needing final root acceptance: all 40 need current qualifying evidence reviewed.

## Proposed minimal architecture

A. Add a private real-evidence exporter alongside the corrected D123 seam, with an explicit exclusive temporary destination outside tracked paths. Prefer exporting while holding the actual accepted generation A/B bundles, observed diagnostics, successful D3 publication handles and R5 value. Reuse the existing execution exactly once; do not recompile to invent metadata or copy stale roots. No installed/public API widening.

B. Export canonical candidate payload plus separate provenance attestation. The attestation binds exact commit/tree, installed CLI hashes, registry/profile/config identity, source and invalid-source bytes, census/frozen-law hashes, generation identities/jobs, retained files' sizes/SHA256 and successful D3 validation/R5 sealing. Candidate facts carry the actual accepted D3 publication-input root, R5 root, R2 invalid diagnostic and enrollment identity. Candidate status is always unaccepted. Runtime workspace paths/timestamps belong in the attestation, not canonical candidate bytes.

C. Input trust boundary: hash-only `d123_live_roots.json` is insufficient. If replaying preserved artifacts, a loader must revalidate complete retained snapshots/actual process evidence with the same source/tool/vector authority and reconstruct accepted typed facts before export; never deserialize arbitrary roots as accepted. Existing diagnostic snapshot exports are explicitly documented as diagnostic only. Smallest implementation is export from already accepted live bundles, leaving an independently checkable retained manifest for review.

D. Resolve route → selected source through `implementation_bindings` / the same action-dispatch selection used by `evidence_for`, plus exact public route authority. Keep review keys as source-stem keys, overlay keys as declared route keys. Update the checker join so a declared route's facts are compared to its exact selected source review entry. Reject ambiguity, missing binding, wrong role/source/language/profile, unselected support source, extra route and duplicates. No renamed/duplicated acceptance entries. Preserve honest topology caps and require every selected source where a route legitimately uses multiple sources.

E. Produce a separate review-candidate file, NOT `accepted`: each row lists the source key, declared route, exact proposed roots and evidence pointers. Required review fields are source_root, policy_root, vector_root, artifact_digest, adapter_root, semantic_root, semantic_execution_root, abi_execution_root, with reviewer/verdict absent until independent acceptance. Execution roots use the checker-owned domain-separated canonical functions. Existing `emit_cell_evidence` can emit a temporary L0-L3 candidate, but compare its source/artifact bytes and policy/vector identities to the installed D123 artifact before joining. A mismatch is a repair/decision finding, never normalized away. The 53 observed sources and 40 qualifying routes are separate inventories.

F. After independent review and supervisor acceptance of exact candidate bytes, mechanically project only explicitly accepted entries into the existing `cabol.family.cell_review/1` ledger and the 40-entry overlay. Do not have the exporter grant PASS or invent a reviewer. L4 provenance `exact_public_route_v1` must be emitted only from the verified real path, never added to synthetic facts. Existing schema validation alone cannot establish provenance.

## Additive RED → GREEN controls required

- Positive real declared-route/source-key mismatch (FC00/PasCard) joins successfully; matching FC01 keys also succeed. FC05/FC06 choose dispatch, never legacy support sources.
- Negative wrong route/language/source/role, forged key, missing or extra route, duplicate source/route/key, and conflicting overlay/ledger facts fail. Mutation of retained source/context/artifact/diagnostic/tool/outcome fails before candidates are emitted.
- Distinct A/B generations successfully seal; copied generation, wrong publication root, stale install receipt and mismatched source/artifact from the library emitter fail.
- Strict duplicate JSON keys fail, including nested l4_facts. Exactly one l4_facts field per selected accepted entry, exactly 40 overlay entries, no silent last-key-wins.
- Serialize/export twice from the same accepted inputs: identical canonical bytes. Merge the same approved candidate twice into a temporary ledger: identical bytes and no new keys/rows. Independent generation pairs must reproduce typed R5 evidence; do not assume unrelated executions' raw generation-dependent attestation bytes are equal.
- Failure leaves no candidate accepted record or partial output; export cannot target tracked metadata or user publication paths. Paired valid distinct temporary directory succeeds.

Existing neutral JSON helper checks were run without any fake acceptance: duplicate top-level/nested keys rejected, valid unique keys accepted, merge twice byte-identical: 4/4. `existing-json-guard-results.json` records them. This is not native producer or final evidence proof.

## Exact output/acceptance surface

Primary potential tracked delta: `test/family/cell_evidence.json`, `test/family/cell_review.json`, `test/family/l4_facts_overlay.json`. New producer/explicit join implementation would be separately reviewed source/tests, not smuggled into a metadata refresh.

`generate-family-contract-coverage` writes `lode/language-family/FAMILY-CONTRACT-COVERAGE.md`, generated blocks in four `examples/family/{README,PORTFOLIO,DEFECTS,EXPOSE}.md` and every FC00–FC07 `SPEC.md`/`STATUS.md` (20 documents total), AND rewrites the R3 generated block in `src/family_evidence/cabol_family_evidence.ml`. That R3 block must remain byte-identical unless a separately approved policy/vector change exists. Checker CLI has no output-root option; generate only in an isolated copied checkout for proposal preparation. Manual blocks/hashes remain protected.

There are zero tracked UPLC/map publications below `examples/family/`; D123 publications live in retained temporary directories. Gate6 does not inherently require creating tracked per-route artifact files. Broader CABOL fixture obligations are separately inventoried in `tracked-artifact-inventory.json`: 83 example UPLC/map pairs; 43 golden fixture directories with compact/pretty candidate pairs and matching immutable goldens (344 files). Inventory is not a claim they changed.

For an exact map delta proposal, generate at the unchanged source/config/path boundary in scratch, list only actual differing tracked files with before/after SHA256 and byte sizes, retain exact commands/source/config/argv and decoded provenance deltas, and preserve all fitting ceilings and unavailable states. No exact changed-file set can be honestly declared from this read-only investigation. `scripts/check_golden_sourcemap_candidates.py --root <scratch-fixture-root> --require-changes` supports scratch audit. `update-golden-sourcemap-candidates` itself writes tracked candidate paths in its current checkout; never run it in the active final tree for preparation. `update-example-sourcemaps` also mutates real paths. Existing map audit's preserved-provenance assumptions must not be weakened for new B05 semantics without a separately reviewed exact proposal.

After accepted projection: census audit, generated checks, complete census, sample parity, exact map validations and independently reviewed final evidence. No synthetic override, tracked refresh, L4 promotion, wider qualification, or push is authorized by this design.
