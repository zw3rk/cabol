# Verification — CU-061-aiken-upgradable-multisig

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-061, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 95-row dual-verdict battery PASS with the approved pluc (24 accept/accept, 71 reject/reject, 0 disclosed; Wave 3d-3 open-world re-expression)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-061-aiken-upgradable-multisig`
- exit: 0 (rows: 190 failures: 0 = 95 battery rows x default -O3 and -O1, approved pluc)
- mechanical state: compiled clean; 95 rows (24 ACCEPT / 69 REJECT wire rows, 2 purpose rows), expect_cabol == expect_original on every row, 0 gap rows

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: multisig_spend/1 | clauses: 3

## karda

- Wave 3e (FAITHFUL): command `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the built karda executable; exit 0 (check), 0 (compile default), 0 (compile -O1).
- Wave 3e battery: 100-row, 26 original accepts, 74 original rejects, 100 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-061-aiken-upgradable-multisig.log). Rows: 100 tested. Example accept row sign-basic; example reject row sign-funds-over-limit. Every verdict was re-derived from validators/multisig.ak and validation.ak:14-223, utils.ak:23-81, types.ak:7-24; the four former DIFF rows are the signer-order sweep (utils.ak:38-49) and now match with expect=reject, artifact=reject.

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1) exit 0. Battery r37-batteries/CU-061.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 98 rows (26 accepts, 72 rejects, e.g. rows acc-init and acc-sign and acc-update and acc-remove accept, rows rej-init-unsorted-signers and rej-sign-limit-exceeded and rej-remove-no-burn and rej-rewarding-purpose reject), default and -O1 agree on every row. Log: r37-batteries/CU-061.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: AikenUpgradableMultisig | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-061: BASE-vs-HEAD agree (pinned pluc, default and -O1, 16 contexts).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-061.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted sign and update quorums; the zero-key witness admits no signature); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (131:15), no artifact. R27 battery CU-061.json: CLAIM-VERIFIED RECORDED-GAP.

## R1 K3 provenance

- CU-061-aiken-upgradable-multisig.karda: no artifact change - correct posture: the artifact already names MultisigDatumV1.MultisigDatum and the module set declares exactly that record (mined from this unit's banner types.ak:7-13); the refusal was checker-side name shadowing (the case-insensitive either-spelling lookup returned the case-colliding sibling MultiSigDatumV1, CU-144's shape); src/karda/locked_surface.ml now prefers the exact canonical CamelCase/snake match with the either-spelling lookup as fallback (lane commit b79b4ac04, tested at check and value level); karda check now exits 0 (was KARD-E2830 at line 126).

## R1 C1 provenance

- Threshold scan membership test re-spelled to the bare-identifier form `IF SIGNATORY CONTAINS MULTISIG-SIGNATORY(WS-IDX)` (FC03 canonical CONTAINS + counted PERFORM, CBL-17 exception; the qualified spelling `SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS` does not parse) — N-of-M threshold semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-061-aiken-upgradable-multisig.cabol: purpose `minting+spending` -> `minting/spending`, lane `w1-cu-0061-cabol` -> `w1-cu-061-cabol`; CU-061-aiken-upgradable-multisig.clog: purpose `minting+spending` -> `minting/spending`, lane `w1-cu-0061-cardalog` -> `w1-cu-061-cardalog`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
