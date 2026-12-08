# Verification — CU-133-plutus-cardano-samples

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.cabol | Contract: CU-133-PLUTUS-CARDANO-SAMPLES | Author: W7-CU-0133-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: PlutusCardanoSamplesMathBounty | params: [Context] | body: [accept]

- (superseded w3d2) controller r1 gate note (corrected 2026-09-30 after the W7 r1 review of CU-133 pascard flagged the
  stale wording): this artifact's A1 header passed the r1 gate AS AUTHORED — no key-block move was
  performed on this file (an earlier version of this note wrongly claimed one).
- (superseded w3d2) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-2.json CU-133-plutus-cardano-samples: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).
- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-133.prefail value-proves the pre-r27 form fail-open (any solution accepted, no arithmetic on surface); squaring check inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (74:11), no artifact. R27 battery CU-133.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-133.json CLAIM-VERIFIED FAITHFUL (21/21 rows: 6 accepts, 15 rejects; rows acc-square-of-3-is-9 and rej-wrong-guess pin the x*x == y leg, default and -O1 agree under the pinned pluc); the r27 refusal and prefail batteries are retired history.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile <artifact>` (default and -O1; battery CU-133, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 10-row wire battery PASS with the approved pluc (4 accept/accept, 6 reject/reject, 0 disclosed; Wave 3d-2 re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 10-row, 4 original accepts, 6 original rejects, 10 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-133-plutus-cardano-samples.log). Rows: 10 tested. Example accept row square-five; example reject row wrong-five.
- (retired form, superseded w3d3) The prior located refusal was KARD-E2905 on `SolutionSquaresToTarget`; that guard is gone.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: validate_solution/1 | clauses: 0

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
