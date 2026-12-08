# Verification — CU-041-cardano-foundation-template-vesting-aike

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-041, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 45-row wire battery PASS with the approved pluc (19 accept/accept, 26 reject/reject, 0 disclosed)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol | Contract: CU-041-VESTING | Author: SMOKE-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: vesting_unlock/1 | clauses: 2

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-3 battery: 19-row, 11 original accepts, 8 original rejects, 19 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-041-cardano-foundation-template-vesting-aike.log).

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard parse` exit 0 (`name: CardanoFoundationTemplateVesting`); `pascard check` exit 0; `pascard compile` default and `pascard compile -O 1` exit 0 with artifacts. Value battery r37-batteries/CU-041.json on original-shaped ScriptContext data (pinned pluc, default and -O1 agree): 4/4 rows match (2 accepts: rows accept-beneficiary-claim, acc-owner-clawback; 2 rejects: rows reject-beneficiary-early, reject-wrong-signer). RESULT: CLAIM-VERIFIED FAITHFUL (r37-batteries/CU-041.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateVesting | params: [ctx] | body: [require-cardano; require-cardano; accept]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-041: BASE-vs-HEAD agree (pinned pluc, default and -O1, 11 contexts).
- lane l88 r27 (PARTIAL, ADDENDUM 13(3)): r27 battery CU-041.json on the pinned original (vesting.ak:30-36): 4/4 subset rows match at default and -O1 (1 accept + 3 rejects; beneficiary claim path exact). Disclosed difference, outside the battery: owner clawback path dropped fail-closed (header + LIMITATIONS.md).
- lane l88 r31 (PARTIAL, ADDENDUM 16, review r30 B1 audit): the 4 battery rows are original-shaped (VestingDatum = Constr 0 [lockUntil, owner, beneficiary], redeemer ignored per vesting.ak:25); no rebuild. B3d fix: the unread owner field stays on the wire but feeds no check (retired "ledger-unreachable" wording corrected). See unit header + LIMITATIONS.md pascard section (lane l88 r31).

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): `.karda` datum read `datum`lock_until` renamed to the imported record's declared field `datum`deadline` (same POSIXTime unlock-time slot; the installed VestingDatumV1 record is the fixture-attested {beneficiary, deadline} canonical) — fixes KARD-E2826 at line 44; strict `>` (KRD-16 vodka valid_after pin) preserved; banner mapping paragraph updated; `karda check` now exits 0.

## R1 C1 provenance

- `IF SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS OWNER-PKH OF VESTING-DATUM` re-spelled to the bare-identifier membership form `IF SIGNATORY CONTAINS OWNER-PKH OF VESTING-DATUM` (the qualified left operand is not a parseable word-form; the CU-017-attested bare idiom, CBL-17's CONTAINS exception) — owner-clawback vs beneficiary+time semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, adabasic, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-041-cardano-foundation-template-vesting-aike.abas: lane `pilot-cu-0041-adabasic` -> `pilot-cu-041-adabasic`; CU-041-cardano-foundation-template-vesting-aike.clog: lane `pilot-cu-0041-cardalog` -> `pilot-cu-041-cardalog`; CU-041-cardano-foundation-template-vesting-aike.karda: lane `pilot-cu-0041-karda` -> `pilot-cu-041-karda`; CU-041-cardano-foundation-template-vesting-aike.pascard: lane `pilot-cu-0041-pascard` -> `pilot-cu-041-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
