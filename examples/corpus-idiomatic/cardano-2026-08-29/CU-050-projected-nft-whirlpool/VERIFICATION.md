# Verification — CU-050-projected-nft-whirlpool

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.cabol | Contract: CU-050-WHIRLPOOL | Author: W3-CU-0050-CABOL
- Wave 3f (lane w3f-cu-050-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 7 proposed rows gives 14/14 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU050.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (re-gated post w3-r1-revise 2026-09-28)
- diagnostic: name: ProjectedNftWhirlpoolHololocker | uses: [PlutusV3] | types: 17 | routines: 5 | statements: 11
- (retired form, superseded w3f) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3f) verdict battery pairs-2.json CU-050-projected-nft-whirlpool: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (12 contexts; verdict-2-20261113.txt).
- (retired form, superseded w3f) lane l88 r27 (PARTIAL, ADDENDUM 13(3)): r27 battery CU-050.json on the pinned original: 7/7 subset rows match at default and -O1 (2 accepts + 5 rejects; PKH-owner Unlock path with inclusive time fence, sig and datum rejections). Disclosed differences, outside the battery: Locked arm, NFT/Receipt owner modes and mint leg unrendered (header + LIMITATIONS.md).

- (retired form, superseded w3f) lane l88 r27 CORRECTION (RECORDED GAP, ADDENDUM 13(3)): the C4 partial above is overturned — its battery used the unit's remapped datum, not source-shaped data. B4's battery CU-050.prefail proves fail-open on the remapped ABI (2 Locked-reading accept-of-reject rows) and fail-closed on source-shaped data (source-accepted PKH-Unlocking rejected) at default and -O1. The unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (152:11), no artifact. R27 battery CU-050.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): `pascard check` exit 0; compile exit 0 at default and -O1; value battery r37-batteries/CU-050.json CLAIM-VERIFIED FAITHFUL (83 rows: 25 accepts, 58 rejects) against the pinned source verdicts at default and -O1 through the pinned pluc (rows acc-locked-full-key-owner, acc-locked-partial, acc-unlocking-after-wait, acc-receipt-owner-locked-rolls, acc-mint-two-receipts, rej-locked-full-ada-short, rej-locked-partial-tokens-lost, rej-unlocking-too-early, rej-receipt-owner-not-burnt, rej-mint-unexpected-name among them). The r27 refusal record and prefail probe are retired history (superseded_by pointers in r27-batteries/).

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-050-projected-nft-whirlpool.abas:18:1: error: [ABAS-E2109]

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen w3f karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 84-row, 26 original accepts, 58 original rejects, 84 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-050-projected-nft-whirlpool.log). Rows: 84 tested. Example accept row acc-locked-full-key-owner; example reject row rej-mint-unexpected-name.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: hololocker_unlock/1 | clauses: 1

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Receipt policy := own script hash: the ScriptCredential(policy)=payc l...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-050-projected-nft-whirlpool.cabol: purpose `spending+minting` -> `spending/minting`; CU-050-projected-nft-whirlpool.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
