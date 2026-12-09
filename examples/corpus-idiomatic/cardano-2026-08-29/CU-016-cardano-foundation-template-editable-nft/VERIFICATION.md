# Verification — CU-016-cardano-foundation-template-editable-nft

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-016-cardano-foundation-template-editable-nft` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 33-row wire battery PASS (12 accept/accept, 21 reject/reject, 0 disclosed; spend and mint legs), 66 runner rows at default and -O1, failures 0
- diagnostic: contract CU-016-EDITABLE-NFT compiles clean at default and -O1 with the params sidecar applied

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateEditableNft | params: [ctx] | body: [case]
- compile: `dune exec pascard -- compile <artifact>` exit 0 (default and -O1); pinned-pluc twin battery (test_ep_dispatch_case, 10 redeemers x default/-O1, locked rewrite vs verbatim original) all agree

- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-016.prefail value-proves the r22 fail-open (3 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (62:15), no artifact. R27 battery CU-016.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1 (`--params corpus-idiomatic/cardano-2026-08-29/r37-batteries/CU-016.params.json`); value battery r37-batteries/CU-016.json CLAIM-VERIFIED FAITHFUL (55/55 rows: 12 accepts, 43 rejects, 0 disclosed differences; both endpoints, spend :118-173 and mint :58-112; pinned pluc, default and -O1 agree).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-016, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1 (PARAMETER SeedTxId/SeedIdx via the --params sidecar); 33-row wire battery PASS with the approved pluc (12 accept/accept, 21 reject/reject, 0 disclosed: the CASE MINTING arm hosts the Mint and Burn legs, EditableNftValidator.scala:58-112)

## karda

- command: `karda check <artifact>` (built exe _build/default/src/karda/karda_main.exe)
- exit: 0
- Wave 3c-3 battery: 24-row, 8 original accepts, 16 original rejects, 24 MATCH + 0 disclosed DIFFs, 0 wrong-accepts, default and -O1 agree under the pinned pluc (r36-batteries/CU-016-cardano-foundation-template-editable-nft.log). Claim: FAITHFUL.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: editable_nft_spend/1 | clauses: 2

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-34 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4 R4MV provenance

- 2026-10-13 (lane R4MV): adabasic LIMITATIONS bullet sharpened — MINTS_ASSET_EXACTLY (ABA-37) landed the exact-quantity read; the named residual is now the own-policy operand (FAM-2) + the input-read name; artifact bytes untouched; route re-run `dune exec adabasic -- parse` exit 0 (accepted row, byte-frozen).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-016-cardano-foundation-template-editable-nft.cabol: purpose `minting+spending` -> `minting/spending`; CU-016-cardano-foundation-template-editable-nft.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.

## r2 capability-1 provenance

- 2026-11-13 (lane r2-88, branch family/pascard-fam1-20261113): artifact rewritten to the locked surface (redeemer case dispatch, r2 capability 1): `case ctx.Redeemer of constr 0/1: accept` with the same verdicts as the canonical original (bare accept on Spend/Burn, reject on every other redeemer). LIMITATIONS.md pascard section re-baselined to the locked body; the remaining gaps (minting, value/mint views, output indexing, ByteString/datum fields, equality) persist pending capabilities 2-9. Mechanical bullets above re-baselined from the route result.
