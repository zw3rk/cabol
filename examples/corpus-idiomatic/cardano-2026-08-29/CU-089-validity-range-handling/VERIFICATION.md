# Verification — CU-089-validity-range-handling

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.abas:75:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol:104:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.cabol:104:36: Syntax error |  104 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |                                    ^ | Error: Unknown keyword '0' | Did you me

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-089-validity-range-handling/CU-089-validity-range-handling.clog:106:42-106:42: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: ValidityRangeHandling | params: [Context] | body: [accept]

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01; fix round per the round-1
  lane review's F1): docs-only posture record — LIMITATIONS.md gained the
  "R4-P3 CC-0238 posture" section (re-derivation posture for this unit's
  CC-0238 higher-order-callback bullets: why no locked surface carries the
  function-typed form, the closest sanctioned spelling per language with
  register citations, the future-campaign unblocking condition, and the
  named-reason adjudication of the unit's in/out mesh edges). No artifact,
  test, ledger, or register byte was touched by this lane.
  
