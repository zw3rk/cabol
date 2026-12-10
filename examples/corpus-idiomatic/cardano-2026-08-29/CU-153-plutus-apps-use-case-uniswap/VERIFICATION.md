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
- Wave 3f (lane w3f-cu-153-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 7 proposed rows gives 14/14 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU153.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseUniswap | params: [Context] | body: [case]
- (retired form, superseded w3f) controller r1 gate fix (2026-09-28): fresh fix lane repaired the grammar defect flagged by this gate
  (CU-146: second enum removed — the grammar admits one action type; CU-150: invented bare
  `require Datum.x >= 0` requirements removed, legs recorded fail-open; CU-153: reserved-word
  constructor `Add` renamed `AddLiquidity`, wire tag unchanged). Controller re-gated: exit 0 parsed-clean.
  Recorded here and in the coverage row; senior reviewers re-review the final bytes.
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-153: BASE-vs-HEAD agree (pinned pluc, default and -O1, 14 contexts).
- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-153.prefail value-proves the pre-r27 form fail-open (bare accepts admit invalid swaps/removes/closes); AMM math + minting gate inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (35:15), no artifact. R27 battery CU-153.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (artifacts shipped, params sidecar r37-batteries/CU-153.params.json); value battery r37-batteries/CU-153.json CLAIM-VERIFIED FAITHFUL (90 rows: 21 accepts, 69 rejects; rows acc-create-first-pool, acc-create-approximate-sqrt, acc-create-second-pool, acc-create-reversed-coins-same-ticker, rej-create-uniswap-coin-missing, rej-create-factory-datum-wrong, rej-create-factory-datum-inline, rej-create-factory-datum-not-in-tx, rej-create-uniswap-coin-not-paid-back, rej-create-same-coins, rej-create-duplicate-pool, rej-create-duplicate-pool-reversed, rej-create-state-coin-not-minted, rej-create-liquidity-too-high, rej-create-liquidity-too-low, rej-create-no-pool-output, rej-create-two-pool-outputs, rej-create-zero-amount, rej-create-pool-datum-wrong-liquidity, rej-create-pool-datum-not-in-tx, acc-swap-valid, acc-swap-reverse-direction, acc-swap-hash-datum, acc-swap-other-mint, rej-swap-product-decreases, rej-swap-zero-new-amount, rej-swap-state-coin-missing-in-output, rej-swap-state-coin-missing-in-input, rej-swap-datum-changed, rej-swap-two-continuing-outputs, rej-swap-no-continuing-output, rej-swap-pool-state-minted, rej-swap-pool-state-burn-entry, acc-close-factory, acc-close-factory-pool-datum-hash, rej-close-factory-uniswap-coin-missing, rej-close-factory-mint-wrong-liquidity, rej-close-factory-state-coin-not-burned, rej-close-factory-extra-mint, rej-close-factory-pool-not-removed, acc-close-factory-reversed-stored-pool, rej-close-factory-uniswap-coin-not-paid-back, rej-close-factory-no-pool-input, rej-close-factory-two-pool-inputs, rej-close-factory-pool-input-no-datum, rej-close-factory-pool-datum-not-in-tx, rej-close-factory-pool-datum-is-factory, acc-close-pool, rej-close-pool-no-factory, rej-close-pool-two-uniswap-coins, acc-remove-liquidity, acc-remove-floor-division, rej-remove-ceil-amounts, rej-remove-zero-diff, rej-remove-all-liquidity, rej-remove-wrong-a-amount, rej-remove-wrong-b-amount, rej-remove-state-coin-missing-in-output, rej-remove-state-coin-missing-in-input, rej-remove-liquidity-not-burned, rej-remove-burn-wrong-amount, rej-remove-extra-mint, rej-remove-other-pool-datum, rej-remove-output-datum-factory, rej-remove-output-no-datum, rej-remove-two-continuing-outputs, acc-add-liquidity, acc-add-floor-sqrt, acc-add-nothing, acc-add-reversed-datum-pool, rej-add-wrong-liquidity-mint, rej-add-wrong-datum-liquidity, rej-add-removes-tokens, rej-add-negative-liquidity, rej-add-state-coin-missing-in-input, rej-add-no-pool-output, rej-add-other-pool-datum, rej-add-extra-mint, rej-add-output-datum-factory, rej-add-zero-old-product, rej-factory-swap, rej-pool-create, rej-factory-remove, acc-mint-one-uniswap-input, acc-mint-uniswap-and-pool-input, acc-mint-one-input-with-both-coins, rej-mint-no-uniswap-input, rej-mint-three-matching-inputs, rej-mint-two-of-a-coin-in-one-input, rej-rewarding-purpose) through the pinned pluc; runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-153.json above.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-153-plutus-apps-use-case-uniswap.abas:20:13: error: [ABAS-E2103]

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
