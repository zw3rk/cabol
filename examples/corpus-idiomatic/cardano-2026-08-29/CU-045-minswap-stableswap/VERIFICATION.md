# Verification — CU-045-minswap-stableswap

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-045-minswap-stableswap` (compile default and -O1, pinned pluc per row, rc 0 = ACCEPT / rc 6 = REJECT)
- exit: 0, failures: 0
- rows: 2 per level (0 ACCEPT, 2 REJECT), expect_cabol == expect_original on every row
- uplc sha256 default: b7647ff2a05944e18eadf328048d74d26bf5cea53f3abfb3c6fdcfefbf5aff54
- uplc sha256 -O1: 66bb453719e4152f3fa0f138b924cd79950217a9a501f6d3d2fecb1aec6b2d2d
- artifact byte-identical (RECORDED GAP as recorded; no .cabol change this wave)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: MinswapStableswap | params: [Context] | body: [case]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-045: BASE-vs-HEAD agree (pinned pluc, default and -O1, 15 contexts).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-045.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted licensed apply; invariant/license legs inexpressible); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (62:15), no artifact. R27 battery CU-045.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-045-minswap-stableswap.abas:18:1: error: [ABAS-E2109]

## karda

- Wave 3f (PARTIAL): command `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen karda binary /tmp/w3f-tools/karda-da5efcf70; exit 0 (check), 0 (compile default), 0 (compile -O1).
- Wave 3f battery: 39-row, 6 original accepts, 33 original rejects, 37 MATCH + 2 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-045-minswap-stableswap.log). Example accept rows wfee-accept and upd-stake-credential-changed; example reject rows wfee-fee-underpaid and upd-value-changed; the DIFF rows are applypool-withdraw-batch-diff (ApplyPool not modelled) and wfee-extra-script-redeemer-diff (no redeemers-map size view). Verdicts were derived from validators/pool_validator.ak:15-326 and :1171-1198, lib/stableswap/types.ak and lib/stableswap/utils.ak.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1 with the sidecar, 31-row battery PASS (5/5 accept, 25/26 reject, 1 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 16 predicate(s))

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("PoolParams has no locked construct and datum relocation would change t...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.
- 2026-10-13 (lane R4P2C, R2 fix round): the round-1 appended clause misfiled WS-POOL-HASH as sidecar external configuration — the artifact itself records WS-POOL-HASH as the pool address's own script hash (.cabol:105-106; the censuses' key at :79) — barred as a parameter channel under SUB-PARAM-1/CBL-41 under both readings of the disclosed SUB-PARAM-1 §5.4 ambiguity; clause rewritten to the CU-044/CU-212 pattern: the NFT/LP/Admin asset identities named as the served external-configuration component, WS-POOL-HASH named as the own-identity (FAM-2) residual with the hash-after-apply fixpoint, the seven deliberately-undeclared parameters unchanged (dead consumers = the recorded gaps). Original bullet text still verbatim; zero artifact bytes; this file's new line is the only other change.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.

## pascard w4c2b provenance

- 2026-12-11 (lane w4c2b): the pascard artifact
  (CU-045-minswap-stableswap.pascard deployed with
  r37-batteries/CU-045.params.json) renders the full pinned
  pool_validator.ak: ApplyPool with the five order steps
  (acc-apply-exchange, acc-apply-deposit, acc-apply-deposit-empty,
  acc-apply-withdraw, acc-apply-withdraw-imbalance,
  acc-apply-withdraw-one-coin, acc-apply-two-orders-reversed,
  acc-apply-pool-datum-by-hash; rejects rej-apply-license-expired,
  rej-apply-license-name-nondigit, rej-apply-amp-changed,
  rej-apply-exchange-underpaid, rej-apply-deposit-below-minimum,
  rej-apply-duplicate-indexes, rej-apply-pool-output-missing,
  rej-apply-mint-extra-token, rej-apply-order-receiver-mismatch),
  WithdrawAdminFee (acc-wfee-valid, acc-wfee-datum-by-hash;
  rej-wfee-fee-underpaid, rej-wfee-datum-changed,
  rej-wfee-second-redeemer, rej-wfee-admin-token-missing),
  UpdateAmpOrStakeCredential (acc-upd-amp-changed,
  acc-upd-stake-changed; rej-upd-value-changed,
  rej-upd-pool-output-two) and the purpose gate (rej-purpose-minting).
  Battery r37-batteries/CU-045.json (28 rows: 12 accepts, 16 rejects)
  verifies CLAIM-VERIFIED FAITHFUL at default (-O3) and -O1 under
  the pinned pluc; see r37-batteries/CU-045.log. Verdicts were derived
  from the pinned pool_validator.ak, lib/stableswap/pool_utils.ak,
  lib/stableswap/utils.ak and lib/stableswap/types.ak at the pinned
  commit, with the expected order outputs computed by the same
  integer formulas (amp 2000, fee 100/10000, admin fee 5000/10000).
