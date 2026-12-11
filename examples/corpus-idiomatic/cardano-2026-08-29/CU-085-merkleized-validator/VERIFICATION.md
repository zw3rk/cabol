# Verification — CU-085-merkleized-validator

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-085-merkleized-validator/CU-085-merkleized-validator.cabol | Contract: CU-085-MERKLEIZED-VALIDATOR | Author: W4-CU-0085-CABOL

- Wave-3f Stage-A (2026-12-09, cluster B): Wave-3e4-unlock probe — compile exits nonzero at BOTH levels with the located CBL-82 diagnostic, so the lock refusal stands and no rows are proposed (RECORDED GAP, 0 rows). Refusal check: /tmp/w3f-B/verify_CU085.py PASS (both levels refused with CBL-82).
- command: `_build/default/src/cabol.exe compile <artifact> -o <workdir>/cu085.<level>.uplc` (levels default, -O1)
- exit: 1 both levels
- diagnostic: `CPS transformation error: CU-085-merkleized-validator.cabol:245:21: error: [CBL-82] DELEGATED-REDEEMERS cannot be read through DYNAMIC group DELEGATED-REDEEMERS; subscripted reads through it are not supported`
- class: RECORDED GAP (uncompilable; 0 rows)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: MerkleizedValidator | params: [Ctx, StakingValidator] | body: [spending dispatch (delegated_compute / delegated_validation), rewarding dispatch (computation / validation wrappers)]
- lane w3f (2026-12-09): `pascard check` exit 0; `pascard compile` (default and -O1) exit 0 with artifacts shipped; value battery r37-batteries/CU-085.json CLAIM-VERIFIED PARTIAL (36 rows: 9 original accepts, 27 original rejects, 5 disclosed div- rows (div-compute-index-points-at-spend, div-compute-index-out-of-range, div-compute-index-negative) where the source rejects a wrong redeemer index and the artifact accepts; rejects hold (rej-compute-index-points-at-spend, rej-validation-index-negative)) at default and -O1 through the pinned pluc; script parameter r37-batteries/CU-085.params.json.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-085.json.
- (retired form, superseded w3f) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3f) verdict battery pairs-2.json CU-085-merkleized-validator: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).

- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-085.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: undelegated and key-credential-side spends accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (111:11), no artifact. R27 battery CU-085.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-085-merkleized-validator.abas:21:5: error: [ABAS-E2107]

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen w3f karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 14-row, 4 original accepts, 10 original rejects, 14 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-085-merkleized-validator.log). Rows: 14 tested. Example accept row sum-of-squares-small; example reject row plain-sum-not-squares. Verdicts were derived from merkelized-validator.ak:104-111 and utils.ak:311-313.
- (retired form, superseded w3f) the earlier KARD-E1060 refusal record is withdrawn.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 19-row battery PASS (5/5 accept, 14/14 reject; dflt/-O1 agree)
- diagnostic: ok (Rewarding, 1 predicate(s))

## R1 C2 provenance

- 2026-10-07 (residual-closure R1 lane C2): re-leveled the SCRIPT-CONTEXT LINKAGE record from the mixed integer level family 01/02/03/04(+05/06) to the canonical identity family 01/05/10/15/20/25 — CBL-33 one-consistent-family law (the mixed spelling refused with PARSE-041: a 05/06 child desugars back onto the 02/03 levels and would re-nest the tree); tree shape, names, usages, tags, PICs all unchanged; depth-5/6 entries re-indented (cols 17/19) so every level number lexes before column 20; route after: `dune exec cabol -- parse <artifact>` exit 0.

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("staking_validator relocates to a deployment-time VALUE SPACES placehol...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  This unit is one of the three karda recorded-gap rows in the class (with CU-083/CU-088): R4P3-dispositions.json carries the refreshed ledger note naming the callback blocker (controller applies the ledger flip).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-085-merkleized-validator.clog: purpose `spending+withdrawal` -> `spending/withdrawal`); coverage.jsonl artifact_sha256 updated for the touched artifact; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## Wave 4c FAITHFUL (lane w4c-trees-ho, 2026-12-11)

- pascard: `scripts/test/pascard/run_battery.py r37-batteries/CU-085.json --cli _build/default/src/pascard/pascard_main.exe --pluc <pinned pluc>`: RESULT CLAIM-VERIFIED FAITHFUL, rows_tested=36 accepts_matched=9 rejects_matched=27 at default and -O1; the five retired index-mismatch rows now reject as rej-compute-index-out-of-range and siblings.
