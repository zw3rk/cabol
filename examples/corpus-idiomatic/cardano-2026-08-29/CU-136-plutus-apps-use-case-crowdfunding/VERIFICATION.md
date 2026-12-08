# Verification — CU-136-plutus-apps-use-case-crowdfunding

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --params <sidecar>` (battery CU-136, default and -O1)
- exit: 0
- mechanical state: 40-row wire battery PASS with the approved pluc at default and -O1 (15 accept/accept, 25 reject/reject, 0 disclosed; Wave 3d-3 raw redeemer tag dispatch closes the index-only redeemer decode row)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.cabol | Contract: CU-136-CROWDFUNDING | Author: W2-CU-136-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: campaign_spend/1 | clauses: 6

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the frozen `karda_main.exe`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 continuation 2 battery: 38-row, 14 original accepts, 24 original rejects, 38 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-136-plutus-apps-use-case-crowdfunding.log). Rows: 38 tested. Example accept row acc-collect-in-window-owner; example reject row rej-collect-upper-closed-at-collection.
- (retired form, superseded w3d3c2) The prior located refusal gap is retired.

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, `pascard compile` exit 0 at default and -O1 (frozen pascard_main.exe, with --params r37-batteries/CU-136.params.json); value battery r37-batteries/CU-136.json CLAIM-VERIFIED FAITHFUL (38 rows, pinned pluc at default and -O1: 14 accepts, 24 rejects, all matching the source). Former payload div- rows now accept/accept: acc-collect-redeemer-payload, acc-refund-redeemer-payload; new corner rows acc-collect-redeemer-two-payload, rej-collect-redeemer-payload-wrong-signer, rej-refund-redeemer-payload-unsigned, rej-redeemer-list.
- (superseded w3d3) lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1 (with --params r37-batteries/CU-136.params.json); value battery r37-batteries/CU-136.json CLAIM-VERIFIED PARTIAL (34 rows by source verdict: 13 accepts, 21 rejects; 32 agree, 2 disclosed div- rows on payload-carrying redeemers): Collect and Refund both rendered over the Campaign parameters.
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- (retired form, superseded w3d2) diagnostic: name: PlutusAppsUseCaseCrowdfunding | params: [ctx] | body: [require-cardano; case]
- (retired form, superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d2) verdict battery pairs-3.json CU-136: BASE-vs-HEAD agree (pinned pluc, default and -O1, 16 contexts).
- (retired form, superseded w3d2) lane l88 r27 (PARTIAL, ADDENDUM 13(3)): r27 battery CU-136.json verifies 6/6 rows at default and -O1 (2 accepts + 4 rejects). Disclosure: PARTIAL subset: both branches exact on the artifact datum ABI; disclosed difference only the datum-ABI relocation (campaign deadline/collectionDeadline/owner move from validator parameters into the spent datum, source-shaped datums fail the 4-field decode fail-closed); see unit header + LIMITATIONS.md pascard section. SUPERSEDED by the r31 conversion below (the 4-field ABI rejected every bare-key-hash source datum).
- (retired form, superseded w3d2) lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): rewritten artifact — `pascard check` exit 0; `pascard compile` (default and -O1) exit 0 with sidecar r32-batteries/CU-136.params.json (deadline + owner only; collection deadline bound as the per-instance literal 2000), artifacts to /tmp. Battery r32-batteries/CU-136.json: 11 rows (incl. 1 FC refund, 1 DISCLOSED nonbytes-datum). The r31 refusal history stays recorded below (superseded).
- (retired form, superseded w3d2) lane l88 r31 (RECORDED GAP, ADDENDUM 16, review r30 B1, superseded r32): no artifact ships — the bare contributor datum (a bare `B`, Crowdfunding.hs:137) has no surface spelling; the honest DatumIsBareKeyHash guard trips the located [PASC-EP-E008] refusal (parse exit 0, check/compile exit 1 at default and -O1, no artifact). r31 refusal battery r31-batteries/CU-136.json verifies the refusal. See unit header + LIMITATIONS.md pascard section (lane l88 r31).

## R1 L2B provenance

- CU-136-plutus-apps-use-case-crowdfunding.clog: R1 L2B (residual-closure 2026-10-05) re-declared the deployment-parameter relations campaign_deadline/1 and campaign_collection_deadline/1 as `integer::out` producers (header mode sentence updated accordingly; campaign_owner/1 stays `::in`, correctly consuming the tx_signer-bound Owner) — the artifact called them with a fresh variable, the located CLOG-E3009 In-not-bound refusal at 184:34-184:52; with no context producer for a deployment constant, `::out` is the sanctioned spelling (CLG-21/LD-D3), and the clauseless relations still carry no facts so the reject-all posture is unchanged. Route re-run: `dune exec cardalog -- check` exits 0 (cardalog.locked.manifest.v1 rendered). Sibling-language artifacts untouched.

## R4-P2 CU-136-plutus-apps-use-case-crowdfunding provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the Campaign parameters bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
