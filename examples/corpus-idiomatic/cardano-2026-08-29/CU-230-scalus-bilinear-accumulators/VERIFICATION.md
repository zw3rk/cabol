# Verification — CU-230-scalus-bilinear-accumulators

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: error: [CABOL-SYNTAX-ERROR] examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.cabol:217:36

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard, snapshot copy)
- exit: 0
- mechanical state: parsed-clean (re-gated post w5-r1-revise 2026-09-30)
- diagnostic: name: ScalusBilinearAccumulators

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.abas:31:1: [ABAS-E2101] TARGET requires a dott

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda vector: empty

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.clog:186:47-

## R1 C1 provenance

- The VERIFY-MEMBERSHIP and VERIFY-NON-MEMBERSHIP paragraph-final sentences lacked terminating periods, so the parser died at the next paragraph name (reported 320:28): the two END-IF periods are added (COBOL sentence law). R0's note blamed an invented `VERIFY-NON-MEMBERSHIP` verb; it is a declared paragraph dispatched by PERFORM (line 295) — no policy text changed; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01; fix round per the round-1
  lane review's F1): docs-only posture record — LIMITATIONS.md gained the
  "R4-P3 CC-0238 posture" section (re-derivation posture for this unit's
  CC-0238 higher-order-callback bullets: why no locked surface carries the
  function-typed form, the closest sanctioned spelling per language with
  register citations, the future-campaign unblocking condition, and the
  named-reason adjudication of the unit's in/out mesh edges). No artifact,
  test, ledger, or register byte was touched by this lane.
  

## R4CL provenance

- 2026-10-13 (lane R4CL, census-class wave): karda LIMITATIONS "No
  fold/recursion/list traversal…" bullet sharpened — the list-length slice of
  traversal landed as the `count[...]` operator (list-traversal class; the
  byte-list length walk over T_list datum fields and tx views, value-tested in
  test/karda/test_karda_count_route.ml); the bullet now names the landed slice
  and keeps the row's unsanctioned shapes (positional indexing, element-wise
  folds, cons construction, recursion). Zero artifact bytes (the karda row
  keeps its comment-only no-export posture); LIMITATIONS.md and this
  provenance line are the only changes in this unit.
