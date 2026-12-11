# Verification — CU-044-minswap-dex-v2

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-044-minswap-dex-v2` (compile default and -O1, pinned pluc per row, rc 0 = ACCEPT / rc 6 = REJECT)
- exit: 0, failures: 0
- rows: 2 per level (0 ACCEPT, 2 REJECT), expect_cabol == expect_original on every row
- uplc sha256 default: 27a336c5f404d3cb87dac2bd633661b7eb1f67866cb249abe90609a1c6d9c651
- uplc sha256 -O1: 9342ca49276d1559067c2fbef23cb9486f5a8770c1e988e645c0ccbb4db216e1
- artifact byte-identical (RECORDED GAP as recorded; no .cabol change this wave)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: MinswapDexV2 | params: [Context] | body: [case]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-044: BASE-vs-HEAD agree (pinned pluc, default and -O1, 12 contexts).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-044.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: withdrawal-less batching and unauthorized fee-sharing accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (66:15), no artifact. R27 battery CU-044.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-044-minswap-dex-v2.abas:18:1: error: [ABAS-E2109]

## karda

- Wave 4c-2 (FAITHFUL): command `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen karda binary /tmp/w3f-tools/karda-da5efcf70; exit 0 (check), 0 (compile default), 0 (compile -O1).
- Wave 3f battery: 54-row, 11 original accepts, 43 original rejects, 54 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-044-minswap-dex-v2.log). Example accept rows batching-accept and wfs-accept; example reject rows upd-fee-sharing-above-max and wfs-take-too-much. Verdicts were derived from validators/pool_validator.ak:22-139, lib/amm_dex_v2/pool_validation.ak, utils.ak and types.ak. The rewarding validator validate_pool_batching (pool_validator.ak:141-391) is a separate script with its own parameters and is not stated; this artifact is the spending validator validate_pool (no rewarding row).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 26-row battery PASS (5/9 accept, 17/17 reject, 4 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 2 predicate(s))

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("validator parameters authen_policy_id and the pool's own script hash r...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-044-minswap-dex-v2.cabol: purpose `spending+rewarding` -> `spending/rewarding`; CU-044-minswap-dex-v2.clog: purpose `spending+withdrawal` -> `spending/withdrawal`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
