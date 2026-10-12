# Verification — CU-138-plutus-apps-use-case-escrow

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.abas:92:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.cabol:190:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.cabol:190:36: Syntax error |  190 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |                                    ^ | Error: Unknown keyword 

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.clog:123:46-123:46: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseEscrow | params: [Context] | body: [case]

## R1 K3 provenance

- CU-138-plutus-apps-use-case-escrow.karda: import swapped EscrowDatumV1 -> EscrowContributorDatumV1 and reference retargeted to EscrowContributorDatumV1.escrow_contributor_datum (the module declaring exactly the documented CU-148 relocation shape: tag 0, single contributor PubKeyHash field; EscrowDatumV1 declares the CU-017 initiation/active_escrow sum); policy reads no datum field, net relation unchanged (0b fail-closed); datum-module paragraph and policy comment updated; karda check now exits 0 (was KARD-E2830 at line 146).

## R4-P2 CU-138-plutus-apps-use-case-escrow provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the escrowDeadline bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Validator parameters (escrowDeadline + target list) relocate to WORKIN...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).
