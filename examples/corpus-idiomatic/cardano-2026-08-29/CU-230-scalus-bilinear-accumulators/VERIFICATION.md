# Verification — CU-230-scalus-bilinear-accumulators

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.cabol | Contract: CU-230-SCALUS-BILINEAR-ACCUMULATORS | Author: W5-CU-230-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (re-gated post w5-r1-revise 2026-09-30)
- diagnostic: name: ScalusBilinearAccumulators | params: [Context] | body: [accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-230-scalus-bilinear-accumulators: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-230.prefail value-proves the pre-r27 form bare-accept artifact vs abort-on-empty-setup/pairing-failure source; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (85:11), no artifact. R27 battery CU-230.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyG1Accumulator | target: PlutusV3 | validators: 1 | validator 1: VerifyAccumulator (purpose: SPENDING, body items: 1)

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda vector: empty

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: verify_accumulator/1 | clauses: 0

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

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-230-karda): locked rewrite — anyValidator with the Spending purpose cast, no datum declared (generic library, the CU-086 idiom); the membership pairing equation as code up to the first BLS primitive. Route: `dune exec karda -- check` exit 1 with the located `KARD-E2905 line 119 unknown function `bls12_381_millerLoop`` (was exit 1, `karda vector: empty`). The recorded gap stays a gap: CRS indexing (KRD-06), curve values, Poly folds (KRD-07/KRD-13), second loop, finalVerify, and the non-membership leg stand behind the refusal; no kernel rendered (no source comparison to carry one).
