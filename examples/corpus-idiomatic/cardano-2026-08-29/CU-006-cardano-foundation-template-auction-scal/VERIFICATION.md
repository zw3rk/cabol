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

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-006-cardano-foundation-template-auction-scal --compile-timeout 1200` (approved pluc, PARAMETERS via CU-006-*.params.json)
- exit: 0
- mechanical state: 99-row wire battery PASS at default and -O1 (198 results, 0 failures, 0 disclosed gaps; 20 accept/accept, 79 reject/reject)
- diagnostic: contract CU-006-AUCTION compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: auction_spend/1 | clauses: 5

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen `karda_main.exe`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 100-row, 21 original accepts, 79 original rejects, 100 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-006-cardano-foundation-template-auction-scal.log). Example accept row end-win-settles; example reject row bid-output-index-points-at-refund.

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
