# Verification — CU-024-cardano-foundation-template-lottery-scal

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-024, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 76-row wire battery PASS with the approved pluc (20 accept/accept, 56 reject/reject, 0 disclosed; Wave 3d-3 tag-agnostic positional decode)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-024-cardano-foundation-template-lottery-scal --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 76-row wire battery PASS (20 accept/accept, 56 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-024-LOTTERY compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: lottery_spend/1 | clauses: 4

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-2 (open-world re-expression): `PlutusV3.spending[State; Act; lottery]` with the spent input found by out ref and the Lose arms decided (opponent-preimage hash, in-range index, winner payout).
- Net acceptance relation: the decision is the source's own, arm by arm. 60-row original-shaped battery, 11 original accepts, 49 original rejects, 60 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.
- battery: 60-row original-shaped battery via the pinned pluc, 11 original accepts, 49 original rejects, 60 MATCH + 0 disclosed DIFFs, default and -O1 agree (r36-batteries/CU-024-cardano-foundation-template-lottery-scal.log).

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (frozen compiler); `python3 -I scripts/test/pascard/run_battery.py corpus-idiomatic/cardano-2026-08-29/r37-batteries/CU-024.json` (pinned pluc) RESULT: CLAIM-VERIFIED FAITHFUL, log r37-batteries/CU-024.log: 68 rows, 13 accepts (e.g. rows empty-reveal1-accept, one-lose-accept, two-timeout-accept) and 55 rejects (e.g. rows one-reveal2-reject-late, two-lose-reject-underpay, empty-reveal1-reject-two-continuations) match the source verdict at default and -O1, zero disclosed-difference rows. The r27 battery CU-024.json is retired history (`superseded_by`).

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateLotteryScal | params: [ctx] | body: [case]
- (superseded w3d3) command: `dune exec pascard -- check <artifact>` (executed via _build/install/default/bin/pascard)
- (superseded w3d3) exit: 1
- (superseded w3d3) diagnostic: CU-024-cardano-foundation-template-lottery-scal.pascard:44:1: error: [PASC-EP-E008] the datum record holds values the legs cannot read
- (superseded w3d3) `pascard compile` default and `pascard compile -O 1` exit 1, no artifact (same 44:1 diagnostic)
- (superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-024.json re-verifies the refusal (CLAIM-VERIFIED RECORDED-GAP): parse exit 0, check and compile (default, -O1) exit 1 with the same located diagnostic, no artifact.

## R1 K3 provenance

- CU-024-cardano-foundation-template-lottery-scal.karda: import swapped LotteryDatumV1 -> StateV1 and reference retargeted to StateV1.State (the module set's declaration of this unit's own State shape, mined from the unit banner :147-149; LotteryDatumV1 declares the CU-023 sibling shape); policy reads no datum field, net relation unchanged (0b fail-closed); datum-module paragraph updated; karda check now exits 0 (was KARD-E2830 at line 127).

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-OWN-HASH is a disclosed placeholder (CBL-30(3), spending validators...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-34 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.

## Lane 88 r26 provenance

- 2026-11-24 (lane 88 r26, review r23 B2): recorded gap. The r22 rewrite's reject-all (real four-field State datum rejected at the arity-strict cast, every source-shaped accept rejected) is closed by refusal: the nested-variant fourth field is unspellable (record fields must hold leg-readable values). Artifact bytes CHANGED (the rewrite refuses; no artifact ships — the r22 accepted-row bytes are history). Header, LIMITATIONS.md pascard section, and coverage.jsonl row updated to recorded-gap with the live 44:1 refusal.
