# Verification — CU-083-withdraw-zero-stake-validator

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.cabol | Contract: CU-083-WITHDRAW-ZERO-STAKE-VALIDATOR | Author: W7-CU-0083-CABOL

- Wave-3f Stage-A (2026-12-09, cluster B): re-expressed with CBL-41 SCRIPT-PARAMETERS (WITHDRAW-SCRIPT-HASH) + CU-083-*.params.json sidecar.
- command: `_build/default/src/cabol.exe compile <artifact> -o <workdir>/cu083.<level>.uplc --params <sidecar>` (levels default, -O1)
- exit: 0 both levels
- uplc_sha256 default: 9228eea545fc0c11a6c8951f10be9ea0906374b6c7c121fe18bb3ffe011a9
- uplc_sha256 O1: cf98d851fb8c563059035cf74055be9521d021469e3599e6fe9749a
- battery: /tmp/w3f-B/batteries_CU083.py (5 rows) via /tmp/w3f-B/verify_CU083.py (mirrors run_cabol_corpus_batteries.py): indexed-present ACCEPT/ACCEPT wire, wrong-purpose-entry REJECT/ACCEPT gap, negative-index REJECT/REJECT wire, missing-withdrawal-entry REJECT/REJECT wire, minting-purpose REJECT/REJECT purpose — verifier PASS default and -O1 (10/10 rows)
- class: PARTIAL (1 preserved wire ACCEPT + 1 bound gap row)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: WithdrawZeroStakeValidator | params: [Ctx, WithdrawScriptHash] | body: [spending dispatch, redeemer-selected validate_withdraw / _with_amount / _minimal]
- lane w3f (2026-12-09): `pascard check` exit 0; `pascard compile` (default and -O1) exit 0 with artifacts shipped; value battery r37-batteries/CU-083.json CLAIM-VERIFIED PARTIAL (37 rows: 10 original accepts, 27 original rejects, 5 disclosed div- rows (div-with-amount-redeemer-index-points-at-spend, div-with-amount-redeemer-index-out-of-range, div-with-amount-redeemer-index-negative) where the source rejects a wrong redeemer index and the artifact accepts; rejects hold (rej-minimal-index-out-of-range, rej-minimal-index-negative, rej-minimal-wrong-script-hash)) at default and -O1 through the pinned pluc; script parameter r37-batteries/CU-083.params.json.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-083.json.

- (retired form, superseded w3f) controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- (retired form, superseded w3f) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3f) verdict battery pairs-2d.json CU-083-withdraw-zero-stake-validator: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2d-20261113.txt).

- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-083.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: spends with no or key-credential withdrawals accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (109:11), no artifact. R27 battery CU-083.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-083-withdraw-zero-stake-validator.abas:21:5: error: [ABAS-E2107]

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 12-row, 4 original accepts, 8 original rejects, 12 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-083-withdraw-zero-stake-validator.log). Rows: 12 tested. Example accept row single-withdrawal; example reject row index-selects-other. Verdicts follow validate_withdraw_minimal (stake-validator.ak:69-77). validate_withdraw (:27-39) and validate_withdraw_with_amount (:44-64) are not instantiated.
- (retired form, superseded w3d3) the earlier exit 1 / KARD-E2832 refusal record is withdrawn.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1 with the sidecar, 13-row battery PASS (5 accept / 8 reject; dflt/-O1 agree)
- diagnostic: ok (Spending, 1 predicate(s))

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("withdraw_script_hash relocated to WS placeholder VALUE SPACES (CBL-30(...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  This unit is one of the three karda recorded-gap rows in the class (with CU-085/CU-088): R4P3-dispositions.json carries the refreshed ledger note naming the callback blocker (controller applies the ledger flip).

## R4 R4MO provenance

Lane R4MO (map operations census class, 2026-10-13) appended a
`## R4-MO map-operations posture` section to this unit's LIMITATIONS.md
(no artifact bytes changed — accepted rows stay byte-frozen): the
per-bullet sharpening of the map-operations class posture against the
landed cabol keyed datum-map probes (`map-value-of-key`,
`map-contains-key`, `map-entry-count`, `data-as-integer`,
`data-as-bytestring`, src/cps/transform.ml) and the standing residuals
named per bullet (loop-bound map iteration; votes view). Value-level
evidence: the R4-MO block in test/test_call_cps.ml (13 tests, concrete V3
fixtures through the reference evaluator).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-083-withdraw-zero-stake-validator.clog: purpose `spending+withdrawal` -> `spending/withdrawal`); coverage.jsonl artifact_sha256 updated for the touched artifact; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## Wave 4c FAITHFUL (lane w4c-trees-ho, 2026-12-11)

- pascard: `scripts/test/pascard/run_battery.py r37-batteries/CU-083.json --cli _build/default/src/pascard/pascard_main.exe --pluc <pinned pluc>`: RESULT CLAIM-VERIFIED FAITHFUL, rows_tested=37 accepts_matched=10 rejects_matched=27 at default and -O1; the five retired index-mismatch rows now reject as rej-with-amount-redeemer-index-negative and siblings.
