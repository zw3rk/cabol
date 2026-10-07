# Verification — CU-235-imperator-proof-of-concept-contracts

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.ca

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard, snapshot copy)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: ImperatorProofOfConceptContracts

- controller r1 gate note (corrected 2026-09-30 after the W7 r1 review of CU-133 pascard flagged the
  stale wording): this artifact's A1 header passed the r1 gate AS AUTHORED — no key-block move was
  performed on this file (an earlier version of this note wrongly claimed one).

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.abas:52:1: [ABAS-E2101] TARGET

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contra

## R1 K4 provenance

- 2026-10-07 (lane K4, residual-closure R1): `.karda` datum read `datum`pkh` renamed to the imported record's declared (and only) field `datum`beneficiary` (same position-0 PubKeyHash slot; the installed BeneficiaryDatumV1 record's shape_source cites this unit's record for the field name `beneficiary`) — fixes KARD-E2826 at line 81; banner deviation paragraph updated; `karda check` now exits 0.
