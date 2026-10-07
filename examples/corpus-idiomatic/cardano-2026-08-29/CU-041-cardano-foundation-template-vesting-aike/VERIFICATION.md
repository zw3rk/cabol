# Verification — CU-041-cardano-foundation-template-vesting-aike

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol:33:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol:33:36: Syntax error |   33 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |             

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.clog:60:59-60:59: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateVesting | params: [Context] | body: [require; require; accept]

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): `.karda` datum read `datum`lock_until` renamed to the imported record's declared field `datum`deadline` (same POSIXTime unlock-time slot; the installed VestingDatumV1 record is the fixture-attested {beneficiary, deadline} canonical) — fixes KARD-E2826 at line 44; strict `>` (KRD-16 vodka valid_after pin) preserved; banner mapping paragraph updated; `karda check` now exits 0.

## R1 C1 provenance

- `IF SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS OWNER-PKH OF VESTING-DATUM` re-spelled to the bare-identifier membership form `IF SIGNATORY CONTAINS OWNER-PKH OF VESTING-DATUM` (the qualified left operand is not a parseable word-form; the CU-017-attested bare idiom, CBL-17's CONTAINS exception) — owner-clawback vs beneficiary+time semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).
