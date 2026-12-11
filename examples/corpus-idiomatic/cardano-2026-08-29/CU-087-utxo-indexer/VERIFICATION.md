# Verification — CU-087-utxo-indexer

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-087-utxo-indexer/CU-087-utxo-indexer.cabol | Contract: CU-087-UTXO-INDEXER | Author: W4-CU-0087-CABOL

- Wave-3f Stage-A (2026-12-09, cluster B): re-expressed with CBL-41 SCRIPT-PARAMETERS (OWN-HASH) + CU-087-*.params.json sidecar.
- command: `_build/default/src/cabol.exe compile <artifact> -o <workdir>/cu087.<level>.uplc --params <sidecar>` (levels default, -O1)
- exit: 0 both levels
- uplc_sha256 default: c63e01e4a797dfa1c87f7cc6c765417bfb14cbbcb70c183c9284baafecfef09e
- uplc_sha256 O1: e0ab7a12a451949c6aa5ed8f18df18f9ff9f2edba82d0da27c6c929ef7a17b67
- battery: /tmp/w3f-B/batteries_CU087.py (5 rows) via /tmp/w3f-B/verify_CU087.py (mirrors run_cabol_corpus_batteries.py): empty-index ACCEPT/ACCEPT wire, ascending-pairs ACCEPT/ACCEPT wire, position-mismatch REJECT/ACCEPT gap, missing-output REJECT/ACCEPT gap, minting-purpose REJECT/REJECT purpose — verifier PASS default and -O1 (10/10 rows)
- class: PARTIAL (2 preserved wire ACCEPTs + 2 bound gap rows)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: UtxoIndexer | params: [Ctx, SpendingScriptHash] | body: [spending dispatch, indices decode, input fold with pair consumption]
- lane w3f (2026-12-09): `pascard check` exit 0; `pascard compile` (default and -O1) exit 0 with artifacts shipped; value battery r37-batteries/CU-087.json CLAIM-VERIFIED PARTIAL (29 rows: 9 accepts, 20 rejects, all for one_to_one_no_redeemer; one_to_one_with_redeemer is not rendered) at default and -O1 through the pinned pluc; script parameter r37-batteries/CU-087.params.json.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-087.json.
- (retired form, superseded w3f) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3f) verdict battery pairs-2.json CU-087-utxo-indexer: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).

- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-087.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: overspent and output-missing pair spends accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (101:11), no artifact. R27 battery CU-087.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-087-utxo-indexer.abas:21:5: error: [ABAS-E2107]

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen w3f karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 26-row, 8 original accepts, 18 original rejects, 24 MATCH + 2 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-087-utxo-indexer.log). Rows: 26 tested. Example accept row accept-two-inputs-two-pairs-gapped-outputs; example reject row reject-output-index-equal; disclosed DIFF rows diff-withdraw-variant-accepts-artifact-rejects and diff-withdraw-variant-two-inputs-accepts-artifact-rejects (the withdraw-zero variant needs an iteration over tx.redeemers the surface lacks). Verdicts were derived from multi-utxo-indexer.ak:18-131.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 19-row battery PASS (7 accept / 12 reject; dflt/-O1 agree)
- diagnostic: ok (Spending, 3 predicate(s))

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## Wave 4c FAITHFUL (lane w4c-trees-ho, 2026-12-11)

- pascard: `scripts/test/pascard/run_battery.py r37-batteries/CU-087.json --cli _build/default/src/pascard/pascard_main.exe --pluc <pinned pluc>`: RESULT CLAIM-VERIFIED FAITHFUL, rows_tested=36 accepts_matched=11 rejects_matched=25 at default and -O1; new mode-1 rows acc-with-redeemer-two-pairs through rej-with-redeemer-malformed-spend-redeemer match.
- pascard Gate 4c fix (BF-13): the script_redeemers fold now keeps
  Spend-purpose (Constr 1) redeemers and invokes the Coerce callback;
  rows_tested=37 accepts_matched=11 rejects_matched=26 at default and
  -O1, with rej-with-redeemer-mint-purpose-not-spend rejecting.
