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
- Wave 3f Stage-A (2026-12-09): `scripts/run_cabol_corpus_batteries.py --unit CU-230-scalus-bilinear-accumulators`: 11 rows x 2 levels, 0 failures; 9 wire rows agree, 1 gap row (member-32-elements-over-capacity: source ACCEPT, artifact REJECT), 1 purpose row.
- uplc sha256 default: d75e136b92ad4a0b3dfe8e2736da52c3dff4e0801b6b2a22015ecbbd43ed40a1
- uplc sha256 -O1: 52014a1a3f1125ed49889c51e611c2de674c1f38da3fc90d9fc348b78456d7c9

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: ScalusBilinearAccumulators | params: [Ctx] | body: [spending dispatch, redeemer decode, polynomial fold, pairing gates]
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` (default and -O1) exit 0 with artifacts shipped. Value battery r37-batteries/CU-230.json: 32 rows (14 accepts, 18 rejects) match the pinned source verdicts at default and -O1 through the pinned pluc (rows acc-member-1-element, acc-member-2-element, acc-member-3-element, acc-member-5-element, acc-member-negative-and-huge-elements, acc-member-permuted-subset, acc-member-repeated-element, acc-member-empty-subset, acc-member-truncated-setup-map2, rej-member-wrong-proof, rej-member-wrong-subset-element, rej-member-superset-claimed, rej-member-wrong-accumulator, rej-member-empty-setup, rej-member-invalid-g1-point, rej-member-short-g1-point, rej-member-invalid-setup-point-used, rej-member-subset-entry-not-integer, acc-nonmember-element-1, acc-nonmember-element-2, acc-nonmember-element-3, acc-nonmember-negative-element, acc-nonmember-empty-disjoint-set, rej-nonmember-forged-g1-witness, rej-nonmember-forged-g2-witness, rej-nonmember-intersecting-set, rej-nonmember-wrong-generator, rej-nonmember-empty-setup, rej-nonmember-invalid-g2-witness, rej-unknown-redeemer-tag, rej-malformed-redeemer-missing-field, rej-non-spending-purpose); runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-230.json above.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-230-scalus-bilinear-accumulators.abas:21:5: error: [ABAS-E2107]

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen w3f karda executable (da5efcf70)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 35-row, 12 original accepts, 23 original rejects, 35 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-230-scalus-bilinear-accumulators.log). Rows: 35 tested. Example accept row accept-member-two-element-subset; example reject row reject-nonmember-wrong-g1. Real BLS12-381 accumulator, powers-of-tau setup and proofs built with the pinned pluc builtins; every verdict is derived from a scalar model of G1Accumulator.scala:35-78 and Poly.scala:26-31,62-71.
- (retired form, superseded w3f) the earlier exit 1 / KARD-E2832 refusal record is withdrawn.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1]` (test/cardalog/corpus_batteries/CU-230-scalus-bilinear-accumulators_battery.py)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 40-row battery PASS (19 accept / 21 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 14 predicate(s))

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
