# Verification — CU-026-cardano-foundation-template-payment-spli

- date: 2026-09-23 (W1 authoring gate)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyPaymentSplit | target: PlutusV3 | validators: 1 | validator 1: Split (purpose: SPENDING, body items: 2)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.cabol | Contract: CU-026-PAYMENT-SPLITTER | Author: W1-CU-0026-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: split_payment/1 | clauses: 0

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 82, column 114-line 82, column 135: unknown function `EqualSplitPayoutHolds`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplatePaymentSplitterScalus | params: [Context] | body: [accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-026-cardano-foundation-template-payment-spli: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-026.prefail value-proves the r22 fail-open (1 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (74:1), no artifact. R27 battery CU-026.json: CLAIM-VERIFIED RECORDED-GAP.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-026-cardano-foundation-template-payment-spli.abas: lane `w1-cu-0026-adabasic` -> `w1-cu-026-adabasic`; CU-026-cardano-foundation-template-payment-spli.cabol: lane `w1-cu-0026-cabol` -> `w1-cu-026-cabol`; CU-026-cardano-foundation-template-payment-spli.clog: lane `w1-cu-0026-cardalog` -> `w1-cu-026-cardalog`; CU-026-cardano-foundation-template-payment-spli.karda: lane `w1-cu-0026-karda` -> `w1-cu-026-karda`; CU-026-cardano-foundation-template-payment-spli.pascard: lane `w1-cu-0026-pascard` -> `w1-cu-026-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
