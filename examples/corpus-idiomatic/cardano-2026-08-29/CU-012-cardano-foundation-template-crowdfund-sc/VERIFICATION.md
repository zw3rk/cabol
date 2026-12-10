# Verification — CU-012-cardano-foundation-template-crowdfund-sc

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-012, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 88-row wire battery PASS with the approved pluc (17 accept/accept, 67 reject/reject, 4 disclosed: tag-1 datum, trailing-field Withdraw redeemer, two mint-purpose burns; Wave 3d-2 OPEN CampaignDatum)

## cabol

- command: `_build/default/src/cabol.exe compile <artifact> -o <workdir>/CU-012....uplc` (default and `-O 1`; no --params sidecar) and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` (Wave 3f lane w3f-cu-012-cabol, 2026-12-09; harness /tmp/w3f-C1/verify_CU012.py mirrors scripts/run_cabol_corpus_batteries.py)
- exit: 0
- mechanical state: compiled clean at default and -O1; 8-row battery PASS at both levels (16/16 observed == expect_cabol: 2 accept/accept, 5 reject/reject, 1 gap, 1 purpose)
- diagnostic: Wrote <outpath> (compile) | Contract: CU-012-CROWDFUND | Author: W3F-CU-012-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 72-row battery PASS (13/14 accept, 57/58 reject, 2 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending/Minting, 1 entry predicate)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`) via `_build/default/src/karda/karda_main.exe`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- mechanical state: compiled-clean
- diagnostic: clean (the open-world mint-endpoint route replaces the v0.1.0 spend-settlement gap)
- Wave 3d-2: the campaign id is `blake2b256` over `PlutusV3.serialise` of each input's out-ref Data -- exact at every index, so first-input index 30 matches. The spending endpoint stays unstated (no integer indexing into ledger vectors, no closure fold over redeemer index lists).
- battery: 34-row original-shaped battery via the pinned pluc, 10 original accepts, 24 original rejects, 31 MATCH + 3 disclosed DIFFs (the three valid spend rows: donate, withdraw, reclaim), 0 wrong-accepts, default and -O1 agree (r36-batteries/CU-012-cardano-foundation-template-crowdfund-sc.log)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (re-baselined 2026-11-14 for the locked-surface rewrite — see r2 item-4 provenance below)
- diagnostic: name: CardanoFoundationTemplateCrowdfundScal | params: [ctx] | body: [case]
- compile: `dune exec pascard -- compile <artifact>` exit 0 (default and -O1); pinned-pluc truth-table battery (test_ep_int_datum test_cu012_exemplar, enrolled rewrite vs partial older twin on goal-satisfied fixtures + locked goal-short row, default and -O1) all agree

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-012.prefail value-proves the r22 fail-open (3 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (141:15), no artifact. R27 battery CU-012.json: CLAIM-VERIFIED RECORDED-GAP.

## r2 item-4 provenance

- 2026-11-14 (lane r2-88, branch family/pascard-fam1-20261113): artifact rewritten to the locked surface (redeemer case dispatch, Withdraw StartsAfter + totalSum >= goal + SignedBy, Reclaim deadline fence, Create/Donate accept) with the source verdicts preserved (Withdraw follows all three conjuncts; unmatched/non-Constr redeemers reject on both routes; Create/Donate/Reclaim rows agree with the partial older twin on every fixture). LIMITATIONS.md pascard section extended with the r2 provenance note; the remaining gaps (dropped legs, deviation rows, E010 pin on the older route) persist. Mechanical bullets above re-baselined from the route result.

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: DonationMintingPolicy campaign-id bullet refreshed with the R4-P2 parameter-channel check (PAS-26 exists; campaign-id parameterizes a policy absent from the artifact per PAS-01; no consuming leg; raw-Data PASC-E2323 probe-measured; datum-view comparison blocker unchanged). Artifact CU-012-*.pascard NOT touched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-012-cardano-foundation-template-crowdfund-sc.cabol: purpose `spending+minting` -> `spending/minting`; CU-012-cardano-foundation-template-crowdfund-sc.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
