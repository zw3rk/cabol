# Verification — CU-056-cardano-swaps

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-056-cardano-swaps/CU-056-cardano-swaps.cabol | Contract: CU-056-CARDANO-SWAPS | Author: W4-CU-0056-CABOL
- Wave 3f (lane w3f-cu-056-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 7 proposed rows gives 14/14 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU056.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoSwapsTwoWaySwap | uses: [PlutusV3] | types: 15 | routines: 15 | statements: 4
- (retired form, superseded w3f) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3f) verdict battery pairs-3.json CU-056: BASE-vs-HEAD agree (pinned pluc, default and -O1, 13 contexts).

- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-056.prefail value-proves the r22 form wrong at default and -O1 (3 accept-of-reject rows: evidence-less SpendWithMint and asset takes accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (132:15), no artifact. R27 battery CU-056.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): `pascard check` exit 0; compile exit 0 at default and -O1 (params sidecar r37-batteries/CU-056.params.json); value battery r37-batteries/CU-056.json CLAIM-VERIFIED FAITHFUL (103 rows: 33 accepts, 70 rejects) against the pinned source verdicts at default and -O1 through the pinned pluc (rows acc-take1-basic, acc-take2-price-asset2, acc-spend-with-mint-key-signed, acc-mint-valid, acc-withdraw-valid, acc-publish-register, rej-take1-underpaid, rej-take1-first-matching-output-binds, rej-spend-with-mint-pointer-stake, rej-mint-assets-unsorted, rej-mint-wrong-pair-beacon, rej-publish-unregister among them). The r27 refusal record and prefail probe are retired history (superseded_by pointers in r27-batteries/).

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-056-cardano-swaps.abas:18:1: error: [ABAS-E2109]

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 170, column 5-line 170, column 42: unknown function `TakeAssetSettlesBeaconsToContinuation`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: swap_spend/1 | clauses: 12

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-OWN-HASH is the disclosed CBL-30(3) placeholder (VALUE SPACES): unr...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: dapp_hash bullet sharpened — named residual (ScriptHash outside the PAS-26 evidenced type set, PASC-E2322; parameter unconsumed in the mapped validator; raw-Data applies-but-unread PASC-E2323). Artifact bytes NOT touched.

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## R4 R4MV provenance

- 2026-10-13 (lane R4MV): cabol LIMITATIONS bullet sharpened — the per-policy mint census (CBL-42) states the non-empty-mint-under-policy leg exactly; artifact bytes untouched (accepted row, goal §0.7); route re-run `dune exec cabol -- parse` exit 0.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-056-cardano-swaps.cabol: purpose `spending+certifying+minting+rewarding` -> `spending/certifying/minting/rewarding`; CU-056-cardano-swaps.clog: purpose `spending+certifying+minting+rewarding` -> `spending/certifying/minting/rewarding`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
