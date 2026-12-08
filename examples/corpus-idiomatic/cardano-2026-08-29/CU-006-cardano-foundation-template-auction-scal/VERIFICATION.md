# Verification — CU-006-cardano-foundation-template-auction-scal

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact>` (battery CU-006, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1 (PARAMETER OneShotTxId/OneShotIdx via the --params sidecar); 99-row original-shaped wire battery PASS with the approved pluc (20 accept/accept, 79 reject/reject, 0 disclosed: the CASE MINTING arm hosts the START and burn handlers, Auction.scala:367-466); every row is cited to Auction.scala lines and carries the original's verdict.

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-006-cardano-foundation-template-auction-scal/CU-006-cardano-foundation-template-auction-scal.cabol | Contract: CU-006-AUCTION | Author: W2-CU-006-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: auction_spend/1 | clauses: 5

## karda

- Wave 3a (open-world re-expression): the unit is `PlutusV3.spending[`data; Act; logic]` over the source's Datum and Action records; the v0.1.0 `PlutusV3.anyValidator` route and its KARD-E2905 refusal no longer exist, and this artifact replaces them.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3a battery: 76-row, 18 original accepts, 58 original rejects, 63 MATCH + 13 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-006-cardano-foundation-template-auction-scal.log). Rows cover every Bid, End (no bidder and winner), Start-in-spend, mint and burn path of the source.
- The 13 disclosed DIFFs: 11 fail-closed (winner settlements x3, ScriptInfo datum absent x2, second candidate for one indexed element x4, mint purpose x2) and 2 wrong-accepts (the no-bid End with a second token of the auction policy in the seller output or the spent input). See LIMITATIONS.md for each.

## pascard

- lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1 (with the OneShot sidecar r37-batteries/CU-006.params.json); value battery r37-batteries/CU-006.json CLAIM-VERIFIED FAITHFUL (166/166 rows: 39 accepts, 127 rejects; pinned pluc, default and -O1). Supersedes the r27 refusal battery CU-006.json and the r27 CU-006.prefail gap proof (retired history).
- (retired form, superseded w3d2) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d2) exit: 0
- (retired form, superseded w3d2) mechanical state: parsed-clean
- (retired form, superseded w3d2) diagnostic: name: CardanoFoundationTemplateAuctionScal | params: [Context] | body: [case]
- (retired form, superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d2) verdict battery pairs-4.json CU-006: BASE-vs-HEAD agree (pinned pluc, default and -O1, 18 contexts).

- (retired form, superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-006.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows plus 1 reject-of-accept row on seller-unsigned settlements); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (67:15), no artifact. R27 battery CU-006.json: CLAIM-VERIFIED RECORDED-GAP.

## R1 K3 provenance

- CU-006-cardano-foundation-template-auction-scal.karda: combinator datum reference retargeted AuctionStateV1.Datum -> AuctionStateV1.AuctionState (the module's declared tag-0 record the header already documents); policy reads no datum field, net relation unchanged (0b fail-closed); karda check now exits 0 (was KARD-E2830 at line 131).

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-006-cardano-foundation-template-auction-scal.cabol: purpose `minting+spending` -> `minting/spending`; CU-006-cardano-foundation-template-auction-scal.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
