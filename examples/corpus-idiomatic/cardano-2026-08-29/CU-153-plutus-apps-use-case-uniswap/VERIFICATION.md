# Verification — CU-153-plutus-apps-use-case-uniswap

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.cabol | Contract: CU-153-UNISWAP | Author: W4-CU-0153-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseUniswap | params: [Context] | body: [case]
- controller r1 gate fix (2026-09-28): fresh fix lane repaired the grammar defect flagged by this gate
  (CU-146: second enum removed — the grammar admits one action type; CU-150: invented bare
  `require Datum.x >= 0` requirements removed, legs recorded fail-open; CU-153: reserved-word
  constructor `Add` renamed `AddLiquidity`, wire tag unchanged). Controller re-gated: exit 0 parsed-clean.
  Recorded here and in the coverage row; senior reviewers re-review the final bytes.
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-153: BASE-vs-HEAD agree (pinned pluc, default and -O1, 14 contexts).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-153.prefail value-proves the pre-r27 form fail-open (bare accepts admit invalid swaps/removes/closes); AMM math + minting gate inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (35:15), no artifact. R27 battery CU-153.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyPlutusAppsUniswap | target: PlutusV3 | validators: 1 | validator 1: Uniswap (purpose: SPENDING, body items: 1)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 268, column 104-line 268, column 122: unknown function `PoolInvariantHolds`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: uniswap_validator/1 | clauses: 16

## R1 K3 provenance

- CU-153-plutus-apps-use-case-uniswap.karda: combinator datum reference retargeted UniswapDatumV1.UniswapDatum -> UniswapDatumV1.uniswap_pool (the module declares the source's own two-constructor sum uniswap_factory/uniswap_pool; the Pool record is the arm the spending face's dispatched rows read); policy reads no datum field, net relation unchanged (0b fail-closed); datum-module paragraph updated; karda check now exits 0 (was KARD-E2830 at line 268).

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Validator parameters usCoin/c plus the own script hash relocated to CB...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): cabol LIMITATIONS bullet sharpened — the byte-ORDERING relational (FUNCTION LT-BYTES/LE-BYTES) landed 2026-06-15 (cd0eadb06) and is attested in accepted CU-043; the row's residual is the operand class (policy-map enumeration), not the ordering form; artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-153-plutus-apps-use-case-uniswap.cabol: purpose `spending+minting` -> `spending/minting`; CU-153-plutus-apps-use-case-uniswap.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
