# Verification — CU-150-plutus-apps-use-case-stablecoin

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.cabol | Contract: CU-150-STABLECOIN | Author: W4-CU-0150-CABOL
- Wave 3f (lane w3f-cu-150-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 6 proposed rows gives 12/12 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU150.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseStablecoin | params: [Context] | body: [case]
- (retired form, superseded w3f) controller r1 gate fix (2026-09-28): fresh fix lane repaired the grammar defect flagged by this gate
  (CU-146: second enum removed — the grammar admits one action type; CU-150: invented bare
  `require Datum.x >= 0` requirements removed, legs recorded fail-open; CU-153: reserved-word
  constructor `Add` renamed `AddLiquidity`, wire tag unchanged). Controller re-gated: exit 0 parsed-clean.
  Recorded here and in the coverage row; senior reviewers re-review the final bytes.
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-150: BASE-vs-HEAD agree (pinned pluc, default and -O1, 12 contexts).
- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-150.prefail value-proves the pre-r27 form fail-open (bare accepts admit oracle-less/undercollateralized mints); oracle-sig + mint + reserve math inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (51:15), no artifact. R27 battery CU-150.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (artifacts shipped, params sidecar r37-batteries/CU-150.params.json); value battery r37-batteries/CU-150.json CLAIM-VERIFIED FAITHFUL (46 rows: 17 accepts, 29 rejects; rows acc-mint-sc-first, acc-mint-sc-existing, acc-mint-sc-price-from-liabilities, acc-mint-rc-first, acc-mint-rc-existing, acc-redeem-sc, acc-redeem-rc, acc-round-tie-even-down, acc-round-tie-even-up, acc-band-at-min-boundary, acc-band-at-max-boundary, acc-rate-negative-denominator, acc-rate-unnormalized, acc-validity-late-start, acc-continuation-overpaid, acc-extra-outputs, acc-continuation-halves-independent, rej-bad-signature, rej-wrong-oracle-key, rej-signature-over-other-hash, rej-datum-not-carried, rej-datum-other-under-hash, rej-rate-zero-denominator, rej-validity-before-observation, rej-validity-unbounded-lower, rej-mint-qty-wrong, rej-mint-wrong-token, rej-mint-other-policy, rej-mint-missing, rej-below-min-reserve, rej-above-max-reserve, rej-negative-stablecoins, rej-negative-reservecoins, rej-negative-reserves, rej-negative-liabilities, rej-continuation-reserves-off-by-one, rej-continuation-stablecoins-wrong, rej-continuation-policy-changed, rej-continuation-datum-hash, rej-continuation-no-datum, rej-continuation-value-short, rej-continuation-value-elsewhere, rej-unknown-action, rej-redeemer-bare-integer, rej-own-input-missing, rej-minting-purpose) through the pinned pluc; runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-150.json above.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --param ...` (battery CU-150, default and -O1) plus `python3 test/adabasic/corpus_batteries/CU-150-plutus-apps-use-case-stablecoin_battery.py`
- exit: 0
- mechanical state: compiled clean at default and -O1; 20-row wire battery PASS with the approved pluc (7 accept/accept, 13 reject/reject, 0 disclosed; Wave 3f re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen w3f karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 55-row, 16 original accepts, 39 original rejects, 55 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-150-plutus-apps-use-case-stablecoin.log). Example accept row acc-rounding-tie-to-even-up; example reject row rej-reserves-below-min-ratio. Verdicts were derived from an exact Fraction model of Stablecoin.hs:278-349 and the pinned machinery (OnChain.hs:114-141, V2.hs:43-125, Oracle.hs), not from the artifact; the oracle signatures in the rows are real Ed25519 signatures over the message hash.
- (retired form, superseded w3f) the earlier exit 1 / KARD-E2905 refusal record is withdrawn.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1] --params CU-150-plutus-apps-use-case-stablecoin.params.json` (test/cardalog/corpus_batteries/); battery: `nix develop -c python3 test/cardalog/corpus_batteries/CU-150-plutus-apps-use-case-stablecoin_battery.py`
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 61-row battery PASS (20 accept / 41 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 18 predicate(s))
## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Validator parameters: scOracle (195), scStablecoinTokenName (201), scR...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
