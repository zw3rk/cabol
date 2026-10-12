# Verification — CU-154-plutus-apps-use-case-vesting

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.abas:27:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.cabol:77:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.cabol:77:36: Syntax error |   77 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |                                    ^ | Error: Unknown keywor

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.clog:111:47-111:47: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseVesting | params: [Context] | body: [require; require; require; accept]

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): no artifact change — correct posture. The relocated keys `owner`/`tranche1Date`/`tranche2Date` are outside the installed VestingDatumV1 declared set {beneficiary, deadline}; the declared set has a single POSIXTime slot, so no field-name alignment can carry two distinct tranche fences (substituting `deadline` would silently re-write the policy), and the row is recorded-gap: KRD-06's located refusal stands, LIMITATIONS.md karda section sharpened with the blocking form and the unblocking controller decision.

## R4-P2 CU-154-plutus-apps-use-case-vesting provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the two-tranches-plus-owner bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.
