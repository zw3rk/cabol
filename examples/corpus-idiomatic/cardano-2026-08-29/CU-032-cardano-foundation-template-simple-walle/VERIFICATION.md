# Verification — CU-032-cardano-foundation-template-simple-walle

- date: 2026-09-23 (regenerated after pilot revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.abas:15:1: [ABAS-E2101] TARGET requires a dotted target name

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.cabol:75:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.cabol:75:36: Syntax error |   75 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. |      |             

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/default/src/cardalog/cardalog_main.exe)
- exit: 0
- mechanical state: accepted-locked-check (locked module surface, CLG-21; CLG-11 aggregates route-carried since the L2A landing, residual-closure 2026-10-05; lowering remains accepted-pending-route per A6)
- manifest: entry multisig_wallet_spend/1, clauses 7, aggregates [count over owner_signed/2 at 80:5]

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateSimpleWallet | params: [Context] | body: [require-cardano; accept]

## R1 L2A provenance

- CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.clog: header provenance lines updated — the CLG-11 aggregate forms (count/2, sum/3) are route-carried on the locked check route since the L2A aggregate landing (residual-closure 2026-10-05); the stale pre-landing "pending-route" claims were corrected. Clause bodies unchanged. Route: `cardalog check` exit 0.
- LIMITATIONS.md: cardalog-section gap bullets updated — the CLG-11 aggregate (and locked-surface route) claims now record the route-carried status from the L2A landing; historical lane-uncertainty paragraphs left as written.
- VERIFICATION.md: cardalog section re-gated at the L2A HEAD (exit 0, manifest recorded); prior parse-rejected-route-prelock state superseded.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).
