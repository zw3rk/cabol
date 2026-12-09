# Verification — CU-042-cardano-foundation-template-vesting-scal

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-042, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 33-row wire battery PASS with the approved pluc (10 accept/accept, 23 reject/reject, 0 disclosed; Wave 3d-3)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-042-cardano-foundation-template-vesting-scal --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 33-row wire battery PASS (10 accept/accept, 23 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-042-VESTING compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: vesting_withdraw/1 | clauses: 1

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen w3d3c2 karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3c2 battery: 51-row, 16 original accepts, 35 original rejects, 51 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-042-cardano-foundation-template-vesting-scal.log). Rows: 51 tested. Example accept row acc-partial-half; example reject row rej-exceeds-available-by-one. Every verdict was re-derived from VestingValidator.scala and agrees with an independent Python model of the validator on all 51 rows.
- (retired form, superseded w3d3c2) the former located refusal (KARD-E2905 unknown function) is gone.

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1) exit 0. Battery r37-batteries/CU-042.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 51 rows (16 accepts, 35 rejects, e.g. rows acc-partial-half and acc-full-withdraw-after-end and acc-partial-preserves-token and acc-partial-after-previous-release accept, rows rej-unsigned and rej-exceeds-available-by-one and rej-continuing-strips-token and rej-two-vesting-inputs reject), default and -O1 agree on every row. Log: r37-batteries/CU-042.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: CardanoFoundationTemplateVestingScalus | params: [Context] | body: [require; require; accept]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-042: BASE-vs-HEAD agree (pinned pluc, default and -O1, 11 contexts).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-042.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted valid release; the linear-vesting cap guard is inexpressible); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (76:11), no artifact. R27 battery CU-042.json: CLAIM-VERIFIED RECORDED-GAP.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-042-cardano-foundation-template-vesting-scal.cabol: lane `w1-cu-0042-cabol` -> `w1-cu-042-cabol`; CU-042-cardano-foundation-template-vesting-scal.karda: lane `w1-cu-0042-karda` -> `w1-cu-042-karda`; CU-042-cardano-foundation-template-vesting-scal.pascard: lane `w1-cu-0042-pascard` -> `w1-cu-042-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
