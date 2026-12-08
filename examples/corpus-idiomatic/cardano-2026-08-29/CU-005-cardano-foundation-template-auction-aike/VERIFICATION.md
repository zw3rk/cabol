# Verification — CU-005-cardano-foundation-template-auction-aike

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact>` (battery CU-005, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 79-row original-shaped wire battery PASS with the approved pluc (15 accept/accept, 64 reject/reject, 0 disclosed: the START mint handler, auction.ak:43-83, is a CASE MINTING arm); every row is cited to auction.ak lines and carries the original's verdict.

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.cabol | Contract: CU-005-AUCTION | Author: PILOT-CU-0005-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: auction_spend/1 | clauses: 7

## karda

- Wave 3a (open-world re-expression): the unit is `PlutusV3.spending[AD; Act; logic]` over the source's AuctionDatum and Action records; the v0.1.0 `PlutusV3.anyValidator` route and its KARD-E2905 refusal no longer exist, and this artifact replaces them.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3a battery: 61-row, 15 original accepts, 46 original rejects, 55 MATCH + 6 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-005-cardano-foundation-template-auction-aike.log). Rows cover every BID, END (no bid and winner), WITHDRAW, datum-less and purpose path of the source.
- The 6 disclosed DIFFs are all fail-closed (the artifact rejects, the source accepts): two own-script inputs (BID and END), the asset token name pinned to the datum, END with several seller outputs, a non-28-byte asset_policy, and the START mint purpose. See LIMITATIONS.md for each.

## pascard

- command: `_build/default/src/pascard/pascard_main.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateAuction | uses: [PlutusV3]
- (retired form) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-005.prefail value-proved the r22 form wrong at default and -O1; the unit then refused with the located [PASC-EP-E008], no artifact. R27 battery CU-005.json: CLAIM-VERIFIED RECORDED-GAP (superseded).
- lane w3a (Wave 3A PARTIAL, 2026-12-07): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1. Live battery r37-batteries/CU-005.json: CLAIM-VERIFIED PARTIAL, 39 rows through the pinned pluc at both levels (7 accepts matched, 30 rejects matched; rows FAILCLOSED-bid-two-script-inputs and FAILCLOSED-mint-start-unrendered are the two disclosed fail-closed differences, the source accepts and the artifact rejects).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-005-cardano-foundation-template-auction-aike.abas: lane `pilot-cu-0005-adabasic` -> `pilot-cu-005-adabasic`; CU-005-cardano-foundation-template-auction-aike.cabol: purpose `minting+spending` -> `minting/spending`, lane `pilot-cu-0005-cabol` -> `pilot-cu-005-cabol`; CU-005-cardano-foundation-template-auction-aike.clog: purpose `minting+spending` -> `minting/spending`, lane `pilot-cu-0005-cardalog` -> `pilot-cu-005-cardalog`; CU-005-cardano-foundation-template-auction-aike.karda: lane `pilot-cu-0005-karda` -> `pilot-cu-005-karda`; CU-005-cardano-foundation-template-auction-aike.pascard: lane `pilot-cu-0005-pascard` -> `pilot-cu-005-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
