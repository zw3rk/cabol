# Verification — CU-160-wsc-programmable-token-proof-of-concept

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.cabol | Contract: CU-160-WSC-PROGRAMMABLE-TOKEN-PROOF-OF-CONCEPT | Author: W7-CU-0160-CABOL
- Wave 3f (lane w3f-cu-160-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 4 proposed rows gives 8/8 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU160.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: WscProgrammableTokenProofOfConcept | params: [Context] | body: [case]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-160: BASE-vs-HEAD agree (pinned pluc, default and -O1, 11 contexts).
- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-160.prefail value-proves the pre-r27 form refusal: honest guard inexpressible; located E008 diagnostic, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (159:15), no artifact. R27 battery CU-160.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (artifacts shipped, params sidecar r37-batteries/CU-160.params.json); value battery r37-batteries/CU-160.json CLAIM-VERIFIED FAITHFUL (22 rows: 9 accepts, 13 rejects; rows acc-global-at-index-0, acc-global-at-index-1, acc-seize-at-index-1, acc-seize-at-index-0, acc-negative-index-is-first, acc-redeemer-extra-field, acc-withdrawal-amount-ignored, acc-purpose-agnostic, acc-no-datum, rej-global-claim-seize-witnessed, rej-seize-claim-global-witnessed, rej-wrong-index-points-elsewhere, rej-index-out-of-range, rej-index-huge, rej-no-withdrawals, rej-witnessed-key-credential-same-hash, rej-unrelated-credential-only, rej-redeemer-tag-2, rej-redeemer-tag-large, rej-redeemer-bare-integer, rej-redeemer-no-fields, rej-redeemer-bytes-index) through the pinned pluc; runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-160.json above.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --param ...` (battery CU-160, default and -O1) plus `python3 test/adabasic/corpus_batteries/CU-160-wsc-programmable-token-proof-of-concept_battery.py`
- exit: 0
- mechanical state: compiled clean at default and -O1; 13-row wire battery PASS with the approved pluc (3 accept/accept, 10 reject/reject, 0 disclosed; Wave 3f re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 21-row, 8 original accepts, 13 original rejects, 21 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-160-wsc-programmable-token-proof-of-concept.log). Rows: 21 tested. Example accept row accept-seize-index-1; example reject row reject-index-selects-other-entry. Verdicts follow mkProgrammableLogicBase (ProgrammableLogicBase.hs:793-821); the two stake validators are not instantiated.
- (retired form, superseded w3f) the earlier exit 1 / KARD-E2832 refusal record is withdrawn.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1] --params CU-160-wsc-programmable-token-proof-of-concept.params.json` (test/cardalog/corpus_batteries/)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 21-row battery PASS (8 accept / 13 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (multi:Spending+Minting+Rewarding+Certifying+Voting+Proposing, 3 predicate(s))

## R1 C1 provenance

- The final sentence of CHECK-WITNESSED-DELEGATION lacked its terminating period, leaving the sentence open so the parser died at END CONTRACT (reported 305:10): the period after the guard's END-IF is added (COBOL sentence law). R0's note blamed the `END CONTRACT <id>.` word-form; the word-form was never at fault — no policy text changed; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Parameters globalCred/seizeCred relocated to WS- VALUE SPACES placehol...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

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

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-160-wsc-programmable-token-proof-of-concept.cabol: purpose `spending+rewarding` -> `spending/rewarding`; CU-160-wsc-programmable-token-proof-of-concept.karda: purpose `spending+rewarding (base spending validator plus two withdraw-zero stake validators; no locked combinator for rewarding -- no entry registered)` -> `spending/rewarding (base spending validator plus two withdraw-zero stake validators; no locked combinator for rewarding -- no entry registered)`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
