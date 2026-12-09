# Verification — CU-137-plutus-apps-use-case-currency

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-137-plutus-apps-use-case-currency --levels default,O1` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 17-row wire battery PASS (5 accept/accept, 12 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-137-ONE-SHOT-CURRENCY compiles clean at default and -O1 with the params sidecar applied

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard parse`/`check`/`compile` (default and -O1) all exit 0 on the unchanged artifact under its deployment sidecars. Value battery r37-batteries/CU-137.json on original-shaped ScriptContext data (pinned pluc, default and -O1 agree): 12/12 rows match (2 accepts: rows acc-mint-exact-spend, acc-mint-exact-other-fee; 10 rejects: rows rej-empty-mint, rej-mint-wrong-qty, rej-mint-extra-token, rej-mint-foreign-policy, rej-mint-wrong-token, rej-mint-burn, rej-no-designated-spend, rej-wrong-ref-index, rej-wrong-ref-hash, rej-spending-purpose-twin). RESULT: CLAIM-VERIFIED FAITHFUL (r37-batteries/CU-137.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseCurrency | params: [Context] | body: [require; accept]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-5.json CU-137: BASE-vs-HEAD agree (pinned pluc, default and -O1, 9 contexts).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-137.prefail value-proves the pre-r27 form fail-open (arbitrary/empty mints accept on placeholder spend alone); exact-value leg inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (70:11), no artifact. R27 battery CU-137.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-137, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1 (PARAMETER RefTxId/RefIdx/TokenName/Amount via the --params sidecar); 17-row original-shaped wire battery PASS with the approved pluc (5 accept/accept, 12 reject/reject, 0 disclosed); every row is cited to Currency.hs lines and carries the original's verdict.

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the frozen `karda_main.exe`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 continuation 2 battery: 14-row, 3 original accepts, 11 original rejects, 14 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-137-plutus-apps-use-case-currency.log). Rows: 14 tested. Example accept row acc-mint-exact-reordered; example reject row rej-mint-missing-token.
- (retired form, superseded w3d3c2) The prior PARTIAL carried one disclosed DIFF (FAILCLOSED-multi-token-instance); the policy is now parameterized over amts and the two-token instance matches.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: one_shot_mint/1 | clauses: 0

## R4-P2 R4P2P provenance

- LIMITATIONS.md pascard section only: OneShotCurrency bullet sharpened — named residual (no TxOutRef-parameter consuming leg; PAS-26 legs are SignedBy/StartsAtOrAfter only; params line refuses non-Spending purposes, PASC-E2303 probe-measured; raw-Data PASC-E2323). Artifact bytes NOT touched.


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-137-karda): locked rewrite — anyValidator with the Minting purpose cast (R3 blocker retired; own policy id from the ScriptInfo). Route: `dune exec karda -- check` exit 1 with the located `KARD-E2827 line 101 ... unknown TxInfo view `tx`mint`` (was exit 1, `karda vector: empty`). The recorded gap stays a gap: C0's parameter amounts map has no locked spelling; C1's designated pair is a deployment parameter (KRD-12/SUB-PARAM-1). No placeholder invented.
