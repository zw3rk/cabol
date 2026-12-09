# Verification — CU-123-plinth-template-auction

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-123, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 52-row wire battery PASS with the approved pluc (17 accept/accept, 35 reject/reject, 0 disclosed; Wave 3d-3 re-expression)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-123-plinth-template-auction` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 52-row wire battery PASS (17 accept/accept, 35 reject/reject, 0 disclosed), 104 runner rows at default and -O1, failures 0
- diagnostic: contract CU-123-PLINTH-AUCTION compiles clean at default and -O1 with the params sidecar applied

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-123, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 38-row wire battery PASS with the approved pluc (10 accept/accept, 28 reject/reject, 0 disclosed)


## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the frozen `karda_main.exe`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 continuation 2 battery: 53-row battery: 15 original accepts, 38 original rejects, 53 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-123-plinth-template-auction.log). Rows: 53 tested. Example accept row acc-newbid-outbid-with-refund; example reject row rej-newbid-too-late-open.
- (retired form, superseded w3d3c2) The prior located refusal gap is retired.

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1 (with sidecar r37-batteries/CU-123.params.json); value battery r37-batteries/CU-123.json CLAIM-VERIFIED FAITHFUL (52/52 rows: 17 accepts e.g. acc-first-bid-at-min, acc-later-bid-higher-with-refund, acc-payout-with-bid; 35 rejects e.g. rej-bid-no-refund, rej-bid-two-continuing-outputs, rej-payout-lower-bound-neg-inf; pinned pluc, default and -O1 agree; r37-batteries/CU-123.log).
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: PlinthTemplateAuction | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-4.json CU-123: BASE-vs-HEAD agree (pinned pluc, default and -O1, 16 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-123.prefail value-proves the pre-r27 form fail-open (guard-free NewBid accepts everything; Payout at-least accepts overpayments the source rejects); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (68:15), no artifact. R27 battery CU-123.json: CLAIM-VERIFIED RECORDED-GAP.

## R4-P2 CU-123-plinth-template-auction provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the apEndTime bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 2 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
