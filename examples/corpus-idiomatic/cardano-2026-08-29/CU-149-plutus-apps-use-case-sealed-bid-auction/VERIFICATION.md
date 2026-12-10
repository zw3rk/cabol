# Verification — CU-149-plutus-apps-use-case-sealed-bid-auction

- date: 2026-09-26 (W2 authoring gate)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --params <sidecar>` (battery CU-149, default and -O1) plus `python3 test/adabasic/corpus_batteries/CU-149-plutus-apps-use-case-sealed-bid-auction_battery.py`
- exit: 0
- mechanical state: compiled clean at default and -O1; 48-row wire battery PASS with the approved pluc (14 accept/accept, 34 reject/reject, 0 disclosed; Wave 3f re-expression)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-149-plutus-apps-use-case-sealed-bid-auction/CU-149-plutus-apps-use-case-sealed-bid-auction.cabol | Contract: CU-149-SEALED-BID-AUCTION | Author: W2-CU-149-CABOL
- Wave 3f (lane w3f-cu-149-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 11 proposed rows gives 22/22 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU149.py mirrors scripts/run_cabol_corpus_batteries.py)

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1] --params CU-149-plutus-apps-use-case-sealed-bid-auction.params.json` (test/cardalog/corpus_batteries/); battery: `nix develop -c python3 test/cardalog/corpus_batteries/CU-149-plutus-apps-use-case-sealed-bid-auction_battery.py`
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 100-row battery PASS (35 accept / 65 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 24 predicate(s))
## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen w3f karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 125-row, 43 original accepts, 82 original rejects, 125 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-149-plutus-apps-use-case-sealed-bid-auction.log). Example accept row acc-reveal-first; example reject row rej-reveal-seal-without-sign-byte. Verdicts were derived from SealedBidAuction.hs:170-240 and the pinned machinery (OnChain.hs:114-141, V2.hs:43-125), not from the artifact; rows were authored for this unit and spot-checked against the source.
- (retired form, superseded w3f) the earlier exit 1 / KARD-E2905 refusal record is withdrawn.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseSealedBidAuction | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-4.json CU-149: BASE-vs-HEAD agree (pinned pluc, default and -O1, 21 contexts).
- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-149.prefail value-proves the pre-r27 form fail-open (guard-free PlaceBid arm admits duplicate/late bids); sealed-bid hash + state + value gates inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (121:15), no artifact. R27 battery CU-149.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (artifacts shipped, params sidecar r37-batteries/CU-149.params.json); value battery r37-batteries/CU-149.json CLAIM-VERIFIED FAITHFUL (52 rows: 17 accepts, 35 rejects; rows acc-place-first-bid, acc-place-second-bid, acc-place-closed-upper-below, acc-place-extra-ada, acc-place-junk-datum-output, acc-place-halves-independent, rej-place-duplicate-bidder, rej-place-too-late-open, rej-place-too-late-closed, rej-place-unbounded-upper, rej-place-appended-not-consed, rej-place-datum-hash, rej-place-ada-short, rej-place-asset-dropped, rej-place-no-continuation, acc-reveal-first, acc-reveal-later, acc-reveal-last-seal-empty-rest, acc-reveal-duplicate-seals-all-removed, acc-reveal-overpaid, rej-reveal-unknown-seal, rej-reveal-wrong-bidder, rej-reveal-too-early, rej-reveal-unbounded-lower, rej-reveal-too-late-open, rej-reveal-too-late-closed, rej-reveal-value-not-grown, rej-reveal-seal-not-removed, acc-payout-nobody-revealed, acc-payout-asset-split, rej-payout-early, rej-payout-unbounded-lower, rej-payout-asset-elsewhere, rej-payout-asset-short, acc-awaiting-higher-reveal, acc-awaiting-higher-reveal-closed-edge, acc-awaiting-refund-sum, rej-awaiting-reveal-equal, rej-awaiting-reveal-lower, rej-awaiting-reveal-unknown-seal, rej-awaiting-reveal-too-late, rej-awaiting-reveal-refund-missing, rej-awaiting-reveal-refund-short, rej-awaiting-reveal-value-short, rej-awaiting-place-bid, acc-awaiting-payout, rej-awaiting-payout-early, rej-awaiting-payout-owner-short, rej-awaiting-payout-winner-unpaid, rej-finished-state, rej-own-input-missing, rej-minting-purpose) through the pinned pluc; runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-149.json above.

## R4-P2 CU-149-plutus-apps-use-case-sealed-bid-auction provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the apEndTime/apPayoutTime bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Validator parameters (apOwner, apAsset, apEndTime, apPayoutTime) reloc...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
