# Verification — CU-048-nebula

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-048-nebula --levels default,O1` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 34-row wire battery PASS (11 accept/accept, 23 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-048-NEBULA compiles clean at default and -O1 with the params sidecar applied

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: Nebula | params: [Context] | body: [case]
- (superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-4.json CU-048: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts).

- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-048.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: beacon-less Sell and fee-less Buy accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (135:15), no artifact. R27 battery CU-048.json: CLAIM-VERIFIED RECORDED-GAP.
- (superseded w3d3) lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1 (with the sidecar r37-batteries/CU-048.params.json); value battery r37-batteries/CU-048.json CLAIM-VERIFIED PARTIAL (117 rows: 37 artifact accepts, 77 rejects, 3 disclosed fail-closed datum-hash rows FAILCLOSED-sell-royalty-info-by-datum-hash, FAILCLOSED-buy-royalty-info-by-datum-hash and FAILCLOSED-sell-constrained-metadata-by-datum-hash where the source accepts and the artifact rejects; rows acc-sell-honest-value-bid, acc-buy-honest, acc-cancel-listing-owner-signs, rej-sell-fee-underpaid-by-one and rej-buy-seller-underpaid-by-one pin the main legs; default and -O1 agree under the pinned pluc); the r27 refusal and prefail batteries are retired history.
- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1 (with the sidecar r37-batteries/CU-048.params.json); value battery r37-batteries/CU-048.json CLAIM-VERIFIED FAITHFUL (117 rows: 40 accepts and 77 rejects match the source, no disclosed difference; datum-hash rows acc-sell-royalty-info-by-datum-hash, acc-buy-royalty-info-by-datum-hash, acc-sell-constrained-metadata-by-datum-hash, rej-sell-royalty-datum-hash-unresolved and rej-sell-royalty-datum-hash-resolves-to-garbage pin get_data; rows acc-sell-honest-value-bid, acc-buy-honest, acc-cancel-listing-owner-signs, rej-sell-fee-underpaid-by-one and rej-buy-seller-underpaid-by-one pin the main legs; default and -O1 agree under the pinned pluc; log r37-batteries/CU-048.log).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-048, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 34-row original-shaped wire battery PASS with the approved pluc (11 accept/accept, 23 reject/reject, 0 disclosed rows); every row is cited to nebula.ak lines and carries the original's source-derived verdict. FAITHFUL on the stated narrow slice (Sell/Buy need an inline empty-recipient RoyaltyInfo and protocol_key None; other shapes fail closed without a battery row).

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen Wave 3d-3 compiler with params from r36-batteries/CU-048-nebula.params.json
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 46-row, 18 original accepts, 28 original rejects, 46 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-048-nebula.log). Rows: 46 tested. Example accept row acc-sell-honest; example reject row rej-buy-seller-underpaid. Original verdicts re-derived by running the repo's pinned plutus.json build under the pinned pluc on V2 contexts and by source reads; the battery deployment fixes protocol_key to None.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: nebula_spend/1 | clauses: 6

## R1 K3 provenance

- CU-048-nebula.karda: import swapped TradeDatumV1 -> NebulaTradeDatumV1 and reference retargeted to NebulaTradeDatumV1.NebulaTradeDatum (the module declaring tag 0 with the single owner field the Cancel guard reads; the two-constructor listing/bid sum stays owned by sibling TradeDatumV1); datum-module paragraph and policy comment updated to name the resolved module/type; karda check now exits 0 (was KARD-E2830 at line 145).

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
