# Verification — CU-161-plinth-plutarch-comparison-smart-tokens-

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.cabol | Contract: CU-161-PROGRAMMABLE-LOGIC-GLOBAL | Author: W7-CU-0161-CABOL
- Wave 3f (lane w3f-cu-161-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 5 proposed rows gives 10/10 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU161.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: PlinthPlutarchComparisonSmartTokens | params: [Context] | body: [case]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-161: BASE-vs-HEAD agree (pinned pluc, default and -O1, 13 contexts).
- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-161.prefail value-proves the pre-r27 form refusal: honest guard inexpressible; located E008 diagnostic, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (178:15), no artifact. R27 battery CU-161.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (artifacts shipped, params sidecar r37-batteries/CU-161.params.json); value battery r37-batteries/CU-161.json CLAIM-VERIFIED FAITHFUL (13 rows: 8 accepts, 5 rejects; rows acc-first-withdrawal, acc-second-withdrawal, acc-third-of-three, acc-last-of-four, acc-amount-ignored, acc-redeemer-ignored, acc-purpose-agnostic, acc-minting-context, rej-no-withdrawals, rej-one-other-withdrawal, rej-three-other-withdrawals, rej-key-credential-same-hash, rej-near-hash) through the pinned pluc; runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-161.json above.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --param ...` (battery CU-161, default and -O1) plus `python3 test/adabasic/corpus_batteries/CU-161-plinth-plutarch-comparison-smart-tokens-_battery.py`
- exit: 0
- mechanical state: compiled clean at default and -O1; 9-row wire battery PASS with the approved pluc (2 accept/accept, 7 reject/reject, 0 disclosed; Wave 3f re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 22-row, 13 original accepts, 9 original rejects, 22 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-161-plinth-plutarch-comparison-smart-tokens-.log). Rows: 22 tested. Example accept row third-of-three-accept; example reject row key-credential-same-hash-reject. Verdicts follow mkProgrammableLogicBase (ProgrammableLogicBase.hs:1037-1058); mkProgrammableLogicGlobal is not instantiated.
- (retired form, superseded w3f) the earlier refusal record is withdrawn.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1 with the sidecar, 24-row battery PASS (13/13 accept, 11/11 reject; dflt/-O1 agree)
- diagnostic: ok (Spending+Minting+Rewarding+Certifying+Voting+Proposing, 2 predicate(s))

## R1 K1 provenance

- 2026-10-07 (lane K1, branch family/k1-res01): karda route re-run on this
  unit's artifact — the `KARD-E2832` refusal is confirmed and recorded as the
  row's terminal state (recorded-gap; artifact bytes unchanged). The karda
  residual note is sharpened in LIMITATIONS.md under
  "karda — R1 K1 residual disposition".

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 (KARD-E2832 at the module span (this artifact applies none)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01; fix round per the round-1
  lane review's F1): docs-only posture record — LIMITATIONS.md gained the
  "R4-P3 CC-0238 posture" section (re-derivation posture for this unit's
  CC-0238 higher-order-callback bullets: why no locked surface carries the
  function-typed form, the closest sanctioned spelling per language with
  register citations, the future-campaign unblocking condition, and the
  named-reason adjudication of the unit's in/out mesh edges). No artifact,
  test, ledger, or register byte was touched by this lane.
  

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
