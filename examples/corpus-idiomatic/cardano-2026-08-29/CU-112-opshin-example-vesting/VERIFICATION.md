# Verification — CU-112-opshin-example-vesting

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-112, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 37-row dual-verdict battery PASS with the approved pluc (17 accept/accept, 20 reject/reject, 0 disclosed; Wave 3d-3 tag gate closes the 4 off-tag positional-read rows)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.cabol | Contract: CU-112-VESTING | Author: PILOT-CU-0112-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: vesting_claim/1 | clauses: 1

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen w3d3c2 karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 continuation 2 battery: 50-row, 29 original accepts, 21 original rejects, 50 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-112-opshin-example-vesting.log). Rows: 50 tested. Example accept row own:can-open-lower-D (open lower bound at the deadline); example reject row own:can-open-lower-D-minus-1.

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard parse`/`check`/`compile` (default and -O1) all exit 0 on the unchanged artifact. Value battery r37-batteries/CU-112.json on original-shaped ScriptContext data (pinned pluc, default and -O1 agree): 7/7 rows match (3 accepts: rows accept-after-closed, accept-at-deadline, accept-open-at-1000; 4 rejects: rows reject-before, reject-wrong-signer, reject-no-datum, reject-mint-purpose-twin). RESULT: CLAIM-VERIFIED FAITHFUL (r37-batteries/CU-112.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: OpshinExampleVesting | params: [ctx] | body: [require-cardano; require-cardano; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-112-opshin-example-vesting: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (12 contexts; verdict-2-20261113.txt).
- lane l88 r27 (PARTIAL, ADDENDUM 13(3)): r27 battery CU-112.json verifies the subset on the fetched pinned original (vesting.py): 8/8 rows match at default and -O1 (3 accepts + 5 rejects; closed bounds tick-exact, open b>=deadline agree, datum/purpose rejections agree). Disclosed difference, outside the battery: open lower bound deadline-1 accepted here (route +1 grain) and rejected by the source's tie-break (header + LIMITATIONS.md). SUPERSEDED by the r31 rebuild below (tag-0 artifact datum shape; off-tag row mis-scored).
- lane l88 r31 (PARTIAL, ADDENDUM 16, review r30 B1): r31 battery r31-batteries/CU-112.json verifies 10/10 rows at default and -O1 (4 accepts + 6 rejects), every row built in the original's wire shape (datum Constr 1441327542 [beneficiary, deadline]). Disclosure: off-tag datums accepted by the source (index reads) are rejected here (decided datum-shape strictness); the open-lower-bound deadline-1 corner is now pinned as row accept-open-corner-999. See unit header + LIMITATIONS.md pascard section (lane l88 r31).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-112-opshin-example-vesting.abas: lane `pilot-cu-0112-adabasic` -> `pilot-cu-112-adabasic`; CU-112-opshin-example-vesting.cabol: lane `pilot-cu-0112-cabol` -> `pilot-cu-112-cabol`; CU-112-opshin-example-vesting.clog: lane `pilot-cu-0112-cardalog` -> `pilot-cu-112-cardalog`; CU-112-opshin-example-vesting.karda: lane `pilot-cu-0112-karda` -> `pilot-cu-112-karda`; CU-112-opshin-example-vesting.pascard: lane `pilot-cu-0112-pascard` -> `pilot-cu-112-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
