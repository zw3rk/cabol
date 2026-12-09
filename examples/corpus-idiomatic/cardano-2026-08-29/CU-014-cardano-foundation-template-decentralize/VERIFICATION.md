# Verification — CU-014-cardano-foundation-template-decentralize

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-014-cardano-foundation-template-decentralize --compile-timeout 900` (approved pluc, PARAMETERS via CU-014-*.params.json)
- exit: 0
- mechanical state: 83-row wire battery PASS at default and -O1 (166 results, 0 failures, 0 disclosed gaps; 17 accept/accept, 66 reject/reject)
- diagnostic: contract CU-014-DECENTRALIZED-IDENTITY compiles clean at default and -O1

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, `pascard compile` exit 0 at default and -O1 with the seed script parameter sidecar r37-batteries/CU-014.params.json (frozen compiler, pinned pluc); value battery r37-batteries/CU-014.json CLAIM-VERIFIED FAITHFUL (109/109 rows: 29 accepts, 80 rejects), for example rows transfer-ownership-valid, mint-create-identity-valid and mint-publish-attribute-valid accept, rows mint-publish-attribute-unbounded-upper and revoke-delegate-first-identity-ref-wins reject; log r37-batteries/CU-014.log. The r27 refusal batteries CU-014.json and CU-014.prefail.json are superseded.

- (retired form, superseded w3d3) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d3) exit: 0
- (retired form, superseded w3d3) mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: CardanoFoundationTemplateDecentralize | params: [Context] | body: [case]
- (retired form, superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-3.json CU-014: BASE-vs-HEAD agree (pinned pluc, default and -O1, 14 contexts).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-014.prefail value-proves the r22 fail-open (3 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (80:15), no artifact. R27 battery CU-014.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-014, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 83-row wire battery PASS with the approved pluc (17 accept/accept, 66 reject/reject, 0 disclosed)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen w3d3d karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 67-row, 20 original accepts, 47 original rejects, 67 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-014-cardano-foundation-template-decentralize.log). Rows: 67 tested. Example accept row transfer-ownership-input-two-tokens; example reject row transfer-ownership-output-other-i-token. Every row's expect was re-derived from DecentralizedIdentityValidator.scala (spending :257-346, minting :84-253, helpers :349-384) and agrees with the sibling cardalog PARTIAL battery's original verdicts on the shared rows.
- (retired form, superseded w3d3d) the earlier PARTIAL battery with the single disclosed DIFF transfer-ownership-input-two-tokens is replaced by this battery.

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-014, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 81-row wire battery PASS with the approved pluc (16 accept/accept, 65 reject/reject, 0 disclosed)

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-34 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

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

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-014-cardano-foundation-template-decentralize.cabol: purpose `minting+spending` -> `minting/spending`; CU-014-cardano-foundation-template-decentralize.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34, CBL-42 → CBL-44, KRD-30 → KRD-31.
