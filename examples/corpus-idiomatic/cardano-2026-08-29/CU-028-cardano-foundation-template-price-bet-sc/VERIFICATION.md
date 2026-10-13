# Verification — CU-028-cardano-foundation-template-price-bet-sc

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock (re-gated post w5-r1-revise 2026-09-30)
- diagnostic: error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.cabol:204:36

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard, snapshot copy)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplatePriceBetSc

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.abas:120:1: [ABAS-E2101] TARGET requires a dotted target na

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock (re-gated post w5-r1-revise 2026-09-30)
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-028-cardano-foundation-template-price-bet-sc/CU-028-cardano-foundation-template-price-bet-sc.clog:231:59-231:59: inval

## R1 A1 provenance

- 2026-10-07, residual-closure-2026-10-05 lane A1 (worktree cabol-a1-res01, branch family/a1-res01, baseline c28eeb4ee):
- CU-028-cardano-foundation-template-price-bet-sc.abas — the Win arm's ELSE-less IF-guard (`IF Ctx.ValidityStart > BetState.Deadline THEN REJECT "deadline passed" END IF`; route-refused `150:13 [ABAS-E2101] IF requires ELSE before END IF` — the parser's block IF requires ELSE, `src/adabasic/syntax_parser.ml:709-712`) flattened to the exact-negation flat guard `REQUIRE Ctx.ValidityStart <= BetState.Deadline` per the ABA-27 skeleton (class-card route: guards are flat REQUIRE lines; `<=` is in-grammar, `src/adabasic/syntax.ml` Less_equal; REQUIRE-position comparison on Ctx.ValidityStart has corpus precedent CU-204 `ValidityStart <`), same acceptance relation incl. the fail-closed non-finite-bound class, dropped REJECT message text carried no policy; the stale header sentence "<= has no instance on this surface" retired in the same edit.
- LIMITATIONS.md — adabasic lane-uncertainty (1) superseded in place: the ELSE-less IF-guard spelling it describes no longer exists in the artifact.
- re-gate: `dune exec adabasic -- parse <artifact>` exit 0 (2026-10-07); supersedes the adabasic block above for this stage.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).
