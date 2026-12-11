# Verification — CU-046-sundaeswap-yield-farming-v2-freezer

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-046-sundaeswap-yield-farming-v2-freezer` (compile default and -O1, pinned pluc per row, rc 0 = ACCEPT / rc 6 = REJECT)
- exit: 0, failures: 0
- rows: 2 per level (0 ACCEPT, 2 REJECT), expect_cabol == expect_original on every row
- uplc sha256 default: 89ff8e1089426d0f49945c58254a0e4f1a0de85cc9af03787b6584b6a1ed2ea2
- uplc sha256 -O1: 90ba4f2137f61b89d3071ab63964736415d88a155dfacd23be7a5f57721c21e3
- artifact byte-identical (RECORDED GAP as recorded; no .cabol change this wave)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: SundaeswapYieldFarmingV2Freezer | params: [Context] | body: [require; accept]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-046-sundaeswap-yield-farming-v2-freezer: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).

- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-046.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted signature unlock; the multisig tree is inexpressible); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (70:11), no artifact. R27 battery CU-046.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): PARTIAL. `pascard check` exit 0; `pascard compile` exit 0 at default and -O1; value battery r37-batteries/CU-046.json CLAIM-VERIFIED PARTIAL (40 rows: 18 accepts, 22 rejects) (rows acc-sig-signed, acc-anyof-short-circuits, acc-before-closed-equal, acc-after-open-above, rej-atleast-1of3, rej-before-open-equal, rej-redeemer-not-void and the disclosed div-depth-five-levels-accepts); runner reports RESULT: CLAIM-VERIFIED PARTIAL.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-046-sundaeswap-yield-farming-v2-freezer.abas:18:1: error: [ABAS-E2109]

## karda

- Wave 3f (PARTIAL): command `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen karda binary /tmp/w3f-tools/karda-da5efcf70; exit 0 (check), 0 (compile default), 0 (compile -O1).
- Wave 3f battery: 45-row, 21 original accepts, 24 original rejects, 44 MATCH + 1 disclosed DIFF, default and -O1 agree under the pinned pluc (r36-batteries/CU-046-sundaeswap-yield-farming-v2-freezer.log). Example accept row nested-atleast-of-groups; example reject row before-open-equal; the DIFF row is depth5-tree-beyond-unrolled-bound (source accepts a five-level tree, the four-level unrolled walk rejects it). Verdicts were derived from freezer.ak:9-33 and the pinned blueprint plutus.json; the multisig arm semantics rest on the vendored aicone multisig.ak:21-63, which is outside the pinned blob.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 44-row battery PASS (15 accept / 27 reject / 2 disclosed fail-closed depth rows; dflt/-O1 agree)
- diagnostic: ok (Spending, 14 predicate(s)) | entry: can_unlock/1 | clauses: 1

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## Wave 4c FAITHFUL (lane w4c-trees-ho, 2026-12-11)

- pascard: `scripts/test/pascard/run_battery.py r37-batteries/CU-046.json --cli _build/default/src/pascard/pascard_main.exe --pluc <pinned pluc>`: RESULT CLAIM-VERIFIED FAITHFUL, rows_tested=41 accepts_matched=18 rejects_matched=23 at default and -O1; acc-depth-five-levels accepts and rej-anyof-malformed-sibling rejects as derived in the battery.
