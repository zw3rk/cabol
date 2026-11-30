# Verification — CU-030-cardano-foundation-template-simple-trans

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilySimpleTransfer | target: PlutusV3 | validators: 1 | validator 1: SimpleTransfer (purpose: SPENDING, body items: 2)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.cabol | Contract: CU-030-SIMPLE-TRANSFER | Author: W1-CU-0030-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: simple_transfer/1 | clauses: 4

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 94, column 5-line 94, column 37: unknown function `ContinuingOutputConservesBalance`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateSimpleTransfer | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-030: BASE-vs-HEAD agree (pinned pluc, default and -O1, 14 contexts).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-030.prefail value-proves the r22 form wrong at default and -O1 (1 accept-of-reject row plus 1 reject-of-accept row on Deposit); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (74:23), no artifact. R27 battery CU-030.json: CLAIM-VERIFIED RECORDED-GAP.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-030-cardano-foundation-template-simple-trans.abas: lane `w1-cu-0030-adabasic` -> `w1-cu-030-adabasic`; CU-030-cardano-foundation-template-simple-trans.cabol: lane `w1-cu-0030-cabol` -> `w1-cu-030-cabol`; CU-030-cardano-foundation-template-simple-trans.clog: lane `w1-cu-0030-cardalog` -> `w1-cu-030-cardalog`; CU-030-cardano-foundation-template-simple-trans.karda: lane `w1-cu-0030-karda` -> `w1-cu-030-karda`; CU-030-cardano-foundation-template-simple-trans.pascard: lane `w1-cu-0030-pascard` -> `w1-cu-030-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
