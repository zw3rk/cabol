# Verification — CU-088-linked-list

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.cabol | Contract: CU-088-LINKED-LIST | Author: W4-CU-0088-CABOL

- Wave-3f Stage-A (2026-12-09, cluster B): re-expressed with CBL-41 SCRIPT-PARAMETERS (LIST-SCRIPT/LIST-POLICY/ROOT-KEY) + CU-088-*.params.json sidecar; INSPECT `OF` operand corrected to the DATA param (probed).
- command: `_build/default/src/cabol.exe compile <artifact> -o <workdir>/cu088.<level>.uplc --params <sidecar>` (levels default, -O1)
- exit: 0 both levels
- uplc_sha256 default: 99b3e289335f820edfe520c1a11714ac68927c30357036307440d5227d07f94b
- uplc_sha256 O1: 60e5daadbf2f15d020e81ffad1e02cbfd0f4bf608d8d86b8899efb799b342487
- battery: /tmp/w3f-B/batteries_CU088.py (4 rows) via /tmp/w3f-B/verify_CU088.py (mirrors run_cabol_corpus_batteries.py): no-mint-update ACCEPT/ACCEPT wire, add-step ACCEPT/ACCEPT wire, staking-divergence REJECT/ACCEPT gap, minting-purpose REJECT/REJECT purpose — verifier PASS default and -O1 (8/8 rows)
- class: PARTIAL (2 preserved wire ACCEPTs + 1 bound gap row)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: LinkedList | params: [Context] | body: [accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-088-linked-list: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-088.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: spends with no or foreign list-policy mint accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (129:11), no artifact. R27 battery CU-088.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-088-linked-list.abas:21:5: error: [ABAS-E2107]

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen w3f karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 4c battery: 62-row, 13 original accepts, 49 original rejects, 62 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-088-linked-list.log). Rows: 62 tested. Example accept row accept-update-root-version-bump; example reject row reject-update-version-unchanged; insert accept rows acc-insert-ascending-empty-list, acc-insert-ascending-before-successor and acc-insert-extra-foreign-two-policy-input (an unrelated foreign-policy two-policy input is ignored by validate_singular_authentic_input, linked-list.ak:1570-1578, :1586-1603); insert reject row rej-insert-malformed-second-own-policy-input (a second sole-own-policy two-policy input rejects under the same found-state leg). Verdicts were derived from the example instance validators/examples/linked-list.ak and linked-list.ak, internal.ak, utils.ak and singular-utxo-indexer.ak of the same pin.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1 with the sidecar, 9-row battery PASS (5 accept / 4 reject; dflt/-O1 agree)
- diagnostic: ok (Spending, 1 predicate(s))

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  This unit is one of the three karda recorded-gap rows in the class (with CU-083/CU-085): R4P3-dispositions.json carries the refreshed ledger note naming the callback blocker (controller applies the ledger flip).

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-34 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-088-linked-list.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifact; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.

## Wave 4c FAITHFUL (lane w4c-trees-ho, 2026-12-11)

- karda: `KARDA_BIN=_build/default/src/karda/karda_main.exe python3 scripts/test/family/regen_karda_battery_logs.py CU-088-linked-list`: REGEN ok, rows_tested=62 accepts_matched=13 rejects_matched=49, RESULT CLAIM-VERIFIED at default and -O1; acc-insert-ascending-empty-list, acc-insert-extra-foreign-two-policy-input, rej-insert-second-authentic-input and rej-insert-malformed-second-own-policy-input match their instance verdicts.
