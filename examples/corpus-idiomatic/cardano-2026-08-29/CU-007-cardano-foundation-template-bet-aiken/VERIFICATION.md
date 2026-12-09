# Verification — CU-007-cardano-foundation-template-bet-aiken

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-007, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 62-row wire battery PASS with the approved pluc (12 accept/accept, 50 reject/reject, 0 disclosed: the CREATE mint arm, bet.ak:38-61, is a CASE MINTING arm)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-007-cardano-foundation-template-bet-aiken --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 62-row wire battery PASS (12 accept/accept, 50 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement (124 runs, 0 failures)
- diagnostic: contract CU-007-BET (`SCRIPT-PURPOSE. ANY.`) compiles clean at default and -O1

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-007, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 62-row wire battery PASS with the approved pluc (12 accept/accept, 50 reject/reject, 0 disclosed)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen `karda_main.exe`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 c2 battery: 57-row, 11 original accepts, 46 original rejects, 57 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-007-cardano-foundation-template-bet-aiken.log). Example accept row settle-winner-player1; example reject row settle-payout-datum-hash.

## pascard

- command: `_build/default/src/pascard/pascard_main.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateBet | uses: [PlutusV3]
- lane w3a (Wave 3A PARTIAL, 2026-12-07): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1. Live battery r37-batteries/CU-007.json: CLAIM-VERIFIED PARTIAL, 29 rows through the pinned pluc at both levels (3 accepts matched, 24 rejects matched; rows FAILCLOSED-join-two-script-inputs and FAILCLOSED-create-mint-unrendered are the two disclosed fail-closed differences, the source accepts and the artifact rejects).
- (retired form, superseded w3a) lane l88 r27 (RECORDED GAP): r27 battery CU-007.json refused with the located [PASC-EP-E008] and no artifact; r27 battery CU-007.prefail.json keeps the retired-form proof against r27-batteries/CU-007.prefail.pascard.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-OWN-HASH is a disclosed deployment placeholder (CBL-30(3)); unresol...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-007-cardano-foundation-template-bet-aiken.cabol: purpose `minting+spending` -> `minting/spending`; CU-007-cardano-foundation-template-bet-aiken.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
