# Verification — CU-086-parameter-validation

- date: 2026-09-23 (W1 authoring gate)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-086-parameter-validation.abas:21:5: error: [ABAS-E2107]

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.cabol | Contract: CU-086-PARAMETER-VALIDATION | Author: W1-CU-0086-CABOL

- Wave-3f Stage-A (2026-12-09, cluster B): re-expressed with CBL-41 SCRIPT-PARAMETERS (PARAM-HASH) + CU-086-*.params.json sidecar (raw-CBOR digest; padding probe: raw accepts, padded rejects).
- command: `_build/default/src/cabol.exe compile <artifact> -o <workdir>/cu086.<level>.uplc --params <sidecar>` (levels default, -O1)
- exit: 0 both levels
- uplc_sha256 default: 366b14243db54afc28298cbe5d1bd9e04e6c6247757dc1f342a6b9959d610bd8
- uplc_sha256 O1: d3b83b7a0db22c57055ac98c853763c99168c2ca35307a9f967b1cd2e8f827e1
- battery: /tmp/w3f-B/batteries_CU086.py (5 rows) via /tmp/w3f-B/verify_CU086.py (mirrors run_cabol_corpus_batteries.py): hash-match ACCEPT/ACCEPT wire, hash-match-inner-variant ACCEPT/ACCEPT wire, hash-mismatch REJECT/REJECT wire, bad-redeemer-shape REJECT/REJECT wire, minting-purpose REJECT/REJECT purpose — verifier PASS default and -O1 (10/10 rows)
- class: FAITHFUL (2 wire ACCEPTs + 3 wire REJECTs, zero gap rows; delegation residual disclosed in LIMITATIONS for reviewer adjudication)

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1] --params CU-086-parameter-validation.params.json` (test/cardalog/corpus_batteries/)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 16-row battery PASS (4 accept / 12 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 1 predicate(s))

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed with the frozen w3f karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 16-row, 4 original accepts, 12 original rejects, 16 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-086-parameter-validation.log). Rows: 16 tested. Example accept row accept-hash-ok-wallet-signed; example reject row reject-param-hash-mismatch-wallet-signs (a different wallet signs, its hash differs from hashed_parameter, :186). Verdicts were derived from parameter-validation.ak:171-188.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: ParameterValidation | params: [Ctx, HashedParam0, HashedParam1, HashedParam2] | body: [spending dispatch, redeemer-selected apply and wrapper exports]
- lane w3f (2026-12-09): `pascard check` exit 0; `pascard compile` (default and -O1) exit 0 with artifacts shipped; value battery r37-batteries/CU-086.json CLAIM-VERIFIED FAITHFUL (42 rows: 16 accepts, 26 rejects) at default and -O1 through the pinned pluc; script parameters r37-batteries/CU-086.params.json.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-086.json.
- (retired form, superseded w3f) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3f) verdict battery pairs-2.json CU-086-parameter-validation: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).

- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-086.prefail value-proves the r22 form wrong at default and -O1 (2 accept-of-reject rows: mismatched-parameter and undecodable-redeemer spends accepted); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (76:11), no artifact. R27 battery CU-086.json: CLAIM-VERIFIED RECORDED-GAP.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("hashed_parameter has no validator-parameter construct; datum relocatio...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.


## R4-P3 R4P3 provenance

- 2026-10-13 (lane R4P3, branch family/r4p3-res01): docs-only posture record —
  LIMITATIONS.md gained the "R4-P3 CC-0238 posture" section (re-derivation
  posture for this unit's CC-0238 higher-order-callback bullets: why no locked
  surface carries the function-typed form, the closest sanctioned spelling per
  language with register citations, the future-campaign unblocking condition).
  No artifact, test, ledger, or register byte was touched by this lane.
  

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-086-parameter-validation.abas: lane `w1-cu-0086-adabasic` -> `w1-cu-086-adabasic`; CU-086-parameter-validation.cabol: lane `w1-cu-0086-cabol` -> `w1-cu-086-cabol`; CU-086-parameter-validation.clog: purpose `minting+spending` -> `minting/spending`, lane `w1-cu-0086-cardalog` -> `w1-cu-086-cardalog`; CU-086-parameter-validation.karda: lane `w1-cu-0086-karda` -> `w1-cu-086-karda`; CU-086-parameter-validation.pascard: lane `w1-cu-0086-pascard` -> `w1-cu-086-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-086-karda): locked rewrite — wrapper leg as code on anyValidator with the Spending purpose cast. Route: `dune exec karda -- check` exit 1 with the located `KARD-E2905 line 110 ... unknown function `blake2b_224`` (was exit 1, `karda vector: empty`). Redeemer destructuring and cast check clean; generics, callbacks and the apply family are contract prose. State stays recorded-gap.
