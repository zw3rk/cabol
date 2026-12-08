# Verification — CU-211-pebble-linear-vesting

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile <artifact>` (battery CU, default and -O1)-211
- exit: 0
- mechanical state: compiled clean at default and -O1; 50-row wire battery PASS with the approved pluc (15 accept/accept, 35 reject/reject, 0 disclosed; Wave 3d-3 re-expression)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.cabol | Contract: CU-211-LINEAR-VESTING | Author: W1-CU-0211-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: linear_vesting_claim/1 | clauses: 1

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 134, column 141-line 134, column 165: unknown function `VestingScheduleContinues`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard parse`, `check` and `compile` (default and -O1) exit 0. Battery r37-batteries/CU-211.json, run with scripts/test/pascard/run_battery.py and the pinned pluc: CLAIM-VERIFIED FAITHFUL, 51 rows (17 accepts, 34 rejects, e.g. rows valid-claim-partial-at-half and valid-claim-everything-after-end accept, rows rej-claim-one-over-vested and rej-continuation-claimed-one-short and rej-lower-bound-neginf reject), default and -O1 agree on every row. Log: r37-batteries/CU-211.log.
- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: PebbleLinearVesting | params: [Context] | body: [require; require; accept]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-211: BASE-vs-HEAD agree (pinned pluc, default and -O1, 11 contexts).
- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-211.prefail value-proves the pre-r27 form vacuous fail-closed as compiled (rejects every source-shaped input incl. valid claims); amount/schedule/continuation legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (120:11), no artifact. R27 battery CU-211.json: CLAIM-VERIFIED RECORDED-GAP.

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): `.karda` import retargeted from `VestingDatumV1` (two-field fixture record: {beneficiary, deadline}) to the installed `VestingV1` record — mined from this unit's own clog sibling record, declaring this contract's five-field Vesting state {beneficiary, start, end, total, claimed} — so the policy's `datum`start` read names a declared field; combinator type reference updated to `VestingV1.vesting`; banner module paragraph corrected (start/end/total/claimed typed integer in the record; integer-family ordering vs the PosixTime validity view) — fixes KARD-E2826 at line 108; `karda check` now exits 0.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-211-pebble-linear-vesting.abas: lane `w1-cu-0211-adabasic` -> `w1-cu-211-adabasic`; CU-211-pebble-linear-vesting.cabol: lane `w1-cu-0211-cabol` -> `w1-cu-211-cabol`; CU-211-pebble-linear-vesting.clog: lane `w1-cu-0211-cardalog` -> `w1-cu-211-cardalog`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
