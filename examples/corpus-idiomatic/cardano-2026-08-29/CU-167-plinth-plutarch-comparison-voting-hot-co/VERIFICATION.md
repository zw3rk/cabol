# Verification — CU-167-plinth-plutarch-comparison-voting-hot-co

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-167-plinth-plutarch-comparison-voting-hot-co --workdir <dir>` (approved pluc, default and -O1; the runner passes the unit's `.params.json` sidecar via `--params`)
- exit: 0 (`rows: 48 failures: 0`, 24 battery rows x 2 levels)
- mechanical state: 24-row wire battery PASS (9 accept/accept, 15 reject/reject, 0 disclosed, 0 gap) at default and -O1
- diagnostic: contract CU-167-VOTING compiles clean at default and -O1 (Wave 3e-1)

## pascard

- command: `_build/default/src/pascard/pascard_main.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlinthPlutarchComparisonVotingHotCo | uses: [PlutusV3]
- lane w3a (Wave 3A FAITHFUL, 2026-12-07): `pascard check` exit 0; `pascard compile --params r37-batteries/CU-167.params.json` exit 0 at default and -O1. Live battery r37-batteries/CU-167.json: CLAIM-VERIFIED FAITHFUL, 18 rows through the pinned pluc at both levels (7 accepts matched, e.g. row acc-two-inputs-1-and-5; 11 rejects matched, e.g. row rej-nft-only-in-reference-input; no disclosed difference).
- (retired form, superseded w3a) lane l88 r27/r32: the r27 refusal and the r32 PARTIAL form targeted the pre-Wave-2 surface; r27 battery CU-167.prefail.json keeps the retired-form proof.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-167, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 22-row original-shaped wire battery PASS with the approved pluc (8 accept/accept, 14 reject/reject, 0 disclosed); every row is cited to Voting.hs lines and carries the original's verdict.

## karda

- Wave 3d (open-world re-expression): `PlutusV3.voting[Unit; vote]` with the any-input-holds-one-NFT fold over `tx.in.asset` (Voting.hs:64-74, quantity == 1 per Voting.hs:52), for the instance (cs 0xcc*28, tn NFT).
- Net acceptance relation: the decision is the source's own, input by input. 18-row original-shaped battery, 7 original accepts, 11 original rejects, 18 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d battery: 18-row, 7 original accepts, 11 original rejects, 18 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-167-plinth-plutarch-comparison-voting-hot-co.log).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: hot_committee_vote/1 | clauses: 0
- controller r1 gate fix (2026-09-29): 2026-09-29 r1 gate: controller header-layout fix — unwrapped the wrapped purpose value onto one line; normalized the lane id to zero-padded form; pins unchanged (verified from the fixed header)

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("csData/tnData (Voting.hs 90) are applied-validator parameters with no ...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
