# Verification — CU-117-vesting-permissioned-oracle

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-117, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 44-row wire battery PASS with the approved pluc (20 accept/accept, 24 reject/reject, 0 disclosed; Wave 3d-3 raw redeemer tag dispatch and positional datum retag)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-117-vesting-permissioned-oracle --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 44-row wire battery PASS (19 accept/accept, 25 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-117-VESTING-ORACLE compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: vesting_oracle_spend/1 | clauses: 6

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen w3d3c2 karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 continuation 2 battery: 44-row, 19 original accepts, 25 original rejects, 44 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-117-vesting-permissioned-oracle.log). Rows: 44 tested. Example accept row claim-honest; example reject row claim-nofee.

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard parse` exit 0 (`name: VestingPermissionedOracle`); `pascard check` exit 0; `pascard compile` default and `pascard compile -O 1` exit 0 with artifacts. Value battery r37-batteries/CU-117.json on original-shaped ScriptContext data (pinned pluc, default and -O1 agree): 12/12 rows match (3 accepts: rows refund-ok, claim-honest, refund-fee-address-27-bytes; 9 rejects: rows refund-nosig, claim-nosig, claim-early, claim-nofee, bad-redeemer-tag2, minting-purpose, refund-signed-by-beneficiary-only, claim-oracle-info-below-limit, claim-no-reference-inputs). RESULT: CLAIM-VERIFIED FAITHFUL (r37-batteries/CU-117.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: VestingPermissionedOracle | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-4.json CU-117: BASE-vs-HEAD agree (pinned pluc, default and -O1, 18 contexts).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-117.prefail value-proves the pre-r27 form fail-open (Claim accepts beneficiary-signed/deadline-passed/fee-paid claims with no oracle input satisfying info > limit); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (106:15), no artifact. R27 battery CU-117.json: CLAIM-VERIFIED RECORDED-GAP.
- (retired form, superseded w3d2) lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): the Refund-only form compiles; `pascard parse` and `pascard check` exit 0 (params [ctx]). R32 battery r32-batteries/CU-117.json verifies 7/7 non-Claim rows (acc-refund-source-signed, acc-refund-source-among-signers, rej-refund-beneficiary-signed, rej-refund-unsigned, rej-redeemer-constr2, FAILCLOSED-strict-decode-refund-7field-datum, rej-mint-purpose-twin) plus 2 FAILCLOSED rows (source-accept full-valid Claim FAILCLOSED-claim-full-valid and rej-claim-no-oracle; 7-field-datum strictness) at default and -O1 with the pinned pluc. The r27 fail-open and refusal history stay recorded above (superseded).

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-117-vesting-permissioned-oracle.cabol: lane `w1-cu-0117-cabol` -> `w1-cu-117-cabol`; CU-117-vesting-permissioned-oracle.clog: lane `w1-cu-0117-cardalog` -> `w1-cu-117-cardalog`; CU-117-vesting-permissioned-oracle.karda: lane `w1-cu-0117-karda` -> `w1-cu-117-karda`; CU-117-vesting-permissioned-oracle.pascard: lane `w1-cu-0117-pascard` -> `w1-cu-117-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
