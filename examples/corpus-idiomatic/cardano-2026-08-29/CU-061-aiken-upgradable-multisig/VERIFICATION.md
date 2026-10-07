# Verification — CU-061-aiken-upgradable-multisig

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.abas:77:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.cabol:124:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.cabol:124:36: Syntax error |  124 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |                                    ^ | Error: Unknown keyword '0' | Di

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-061-aiken-upgradable-multisig/CU-061-aiken-upgradable-multisig.clog:98:44-98:44: invalid character '['

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: AikenUpgradableMultisig | params: [Context] | body: [case]

## R1 K3 provenance

- CU-061-aiken-upgradable-multisig.karda: no artifact change - correct posture: the artifact already names MultisigDatumV1.MultisigDatum and the module set declares exactly that record (mined from this unit's banner types.ak:7-13); the refusal was checker-side name shadowing (the case-insensitive either-spelling lookup returned the case-colliding sibling MultiSigDatumV1, CU-144's shape); src/karda/locked_surface.ml now prefers the exact canonical CamelCase/snake match with the either-spelling lookup as fallback (lane commit b79b4ac04, tested at check and value level); karda check now exits 0 (was KARD-E2830 at line 126).

## R1 C1 provenance

- Threshold scan membership test re-spelled to the bare-identifier form `IF SIGNATORY CONTAINS MULTISIG-SIGNATORY(WS-IDX)` (FC03 canonical CONTAINS + counted PERFORM, CBL-17 exception; the qualified spelling `SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS` does not parse) — N-of-M threshold semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).
