# Verification — CU-134-plutus-scaffold

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-134-plutus-scaffold` (approved pluc, `--params` from the sidecar)
- exit: 0
- mechanical state: 15-row wire battery PASS at default and -O1 (30 results, 0 failures, 0 disclosed gaps)
- diagnostic: contract CU-134-NFT-MP compiles clean at default and -O1

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: PlutusScaffold | params: [Context] | body: [require; accept]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-5.json CU-134: BASE-vs-HEAD agree (pinned pluc, default and -O1, 10 contexts).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3); retired form, superseded w3c): the pre-r27 form was value-proved fail-open by r27 battery CU-134.prefail (ref-consumption leg missing); the unit was refused at that time. Wave 3c FAITHFUL (2026-12-08): the compositional surface renders the anchor-UTxO leg, so the quantity-only mint is now rejected by row rej-anchor-unspent and the anchor-spent mint is accepted by row acc-anchor-spent of r37-batteries/CU-134.json (CLAIM-VERIFIED FAITHFUL at default and -O1).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile <artifact> --params <sidecar>` (battery CU-134, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 10-row wire battery PASS with the approved pluc (2 accept/accept, 8 reject/reject, 0 disclosed; Wave 3d-2 re-expression)

## karda

- Wave 3d (open-world re-expression): `PlutusV3.minting[`data; nft]` with the anchor out-ref fold over `tx.in.txid`/`tx.in.ix` (ExampleContracts.hs:27-29) and the exact-quantity mint leg (ExampleContracts.hs:30-31), dispatched for the instance (anchorTx 32-byte 0x41 literal, anchorIx 0; tokName 0x544b4e).
- Net acceptance relation: the decision is the source's own, leg by leg. 10-row original-shaped battery, 2 original accepts, 8 original rejects, 10 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d battery: 10-row, 2 original accepts, 8 original rejects, 10 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-134-plutus-scaffold.log).

## cardalog

- command: `cardalog check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean
- diagnostic: CU-134-plutus-scaffold.clog: ok (Minting, 1 predicate(s))
- command: `cardalog compile <artifact> --params <sidecar> [-O 1]` (default and -O1, sidecar CU-134-plutus-scaffold.params.json)
- exit: 0 (both levels)
- mechanical state: compiled-clean
- battery: test/cardalog/corpus_batteries/CU-134-plutus-scaffold_battery.py, 8 rows (2 accept/accept, 6 reject/reject, 0 disclosed), approved pluc, default and -O1 agree

## R1 C1 provenance

- INSPECT target `TX-INPUT` is a reserved word (src/parser/lexer.mll:300): declared inputs field renamed `TX-INPUTS` with `FIELD-INDEX INPUTS` (CBL-11/GAP-M9), census spelled as the FC04 canonical `INSPECT TX-INPUTS TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO` (GAP-H8 outRef projection) — semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Parameter ref (PTxOutRef, 20) relocated to SELECT UTXO-REFERENCE "TO_B...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-134-plutus-scaffold.cabol: purpose `minting+spending` -> `minting/spending`; CU-134-plutus-scaffold.clog: purpose `spending+minting` -> `spending/minting`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## compile-examples provenance

- 2026-10-15 (lane family/compile-examples): SELECT UTXO-REFERENCE literal pins the disclosed all-zero txid + index 0 instantiation stand-in (banner updated); the TO_BE_FILLED_BY_COMPILER spelling is refused (slot needs hash#index) and the source carries no fixed value (pure PTxOutRef parameter, ExampleContracts.hs 20; upstream file hash-verified). Same stand-in as the unit's pascard artifact; deployment re-pins. LIMITATIONS.md cabol bullet refreshed. Artifact now compiles at -O 1.
