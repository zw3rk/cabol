# CONTROLLER VERIFY — Lane DEMO (midnight-ledger-loop-demo-2026-10-03)

**Controller:** kimi (pane 0:4.1) · **Verdict:** ACCEPT (terminal fail-closed
is a legitimate WO outcome; all load-bearing claims independently reproduced)
**Date:** 2026-10-03

## ACL check

`git status --short`: zero existing files modified; `examples/midnight/`
byte-identical to HEAD (v1 contract moved to scratch per the Phase 0
commitment); only the two new dossier dirs (`midnight-ledger-loop-demo-*`,
`midnight-route-perf-compare-*`) untracked beyond the known never-commit
set. PASS.

## Independent re-runs (controller's own, binary sha256
`3ef691da…ef1bd22a` matching mus's evidence header; v1 file sha
`1c2c5e5b…07214` matching the pin)

Into `SCRATCH/midnight-ledger-loop-2026-10-03/controller-verify/`:

1. **v1** (`r7_ledger_map_loop-v1-final.cabol`): exit 1,
   `:20:8: error: [TYPE004] MOVE: numeric source to alphanumeric destination`
   — verbatim match to EVIDENCE §1. ✓
2. **Shipped golden** (`test/golden/midnight/map_insert_abi/map_insert_abi.cabol`):
   exit 1, **same TYPE004 at 20:4** — the pre-existing front-end/back-end
   pincer CONFIRMED on a committed fixture. This is the lane's most
   consequential finding: the golden passes its unit test only because the
   test invokes lowering directly, bypassing `type_checker.ml`. ✓
3. **v3** (invariant-key loop): exit 1; artifacts written;
   `officialTextCandidateReady: false` and
   `officialIrSourceJsonCandidateReady: false` in the official emitter JSON;
   `official-duplicate-output-wire` present in
   `contract.direct-zkir-official-{emitter,text,emitter.map}.json`. Encoder
   input independently inspected: exactly 4 `wire.map-insert` instructions
   (`instr-0003/0006/0009/0012`), **all four with
   `outputWireIds: ["wire-0006"]`** — byte-exact confirmation of the
   per-generation-wires proposal's premise. ✓
4. **v5** (single insert, no loop): exit 1; irBlockers contain exactly the
   two cited tokens (`official-irsource-data-boundary-semantics-not-lowered`,
   `official-irsource-map-insert-value-type-unsupported`) plus the
   environmental tool-absence chain mus correctly excluded as gate noise;
   `official-duplicate-output-wire` ABSENT — repetition-induced claim
   confirmed. ✓

`status.json` parses as valid JSON and matches the evidence. REPORT.md's
5-item compiler-change proposal is consistent with the reproduced blockers
(item 2 touches codex-controller glue — deferred until that programme
settles, correctly).

## Follow-ups filed by controller

- GAPS.md: new OPEN HIGH entry for the MAP-OF type pincer (with the v4b
  OCCURS compact-emission miscompile footprint noted). Fix is a future
  controller WO after codex's product-workflow programme settles.

## Conclusion

Lane DEMO ACCEPTED. CURRENT-LIMITATIONS.md §9(a) stands (no loop family
with ledger effects exists); the dossier pins exactly why, with a verified,
ordered unblock path. Dossier committed by controller.
