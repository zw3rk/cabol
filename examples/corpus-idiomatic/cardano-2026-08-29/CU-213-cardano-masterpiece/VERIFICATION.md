# Verification — CU-213-cardano-masterpiece

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-213-cardano-masterpiece/CU-213-cardano-masterpiece.cabol | Contract: CU-213-CARDANO-MASTERPIECE | Author: W3-CU-0213-CABOL
- Wave 3f (lane w3f-cu-213-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 5 proposed rows gives 10/10 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU213.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (post-fix re-parse)
- diagnostic: name: CardanoMasterpiece | params: [Context] | body: [require; accept]
- controller r1 gate fix (2026-09-27): dropped the `plutus v3` pragma line and moved `params Context`
  before `purpose minting` — the v3+mint-forms composition is not a grammar combination;
  the body now matches the accepted CU-020/CU-137 minting shell verbatim. Lane require lines unchanged;
  re-parsed clean. Recorded here and in the coverage row; senior reviewers re-review the final bytes.
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-5.json CU-213: BASE-vs-HEAD agree (pinned pluc, default and -O1, 9 contexts).
- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-213.prefail value-proves the pre-r27 form fail-open init entry (no 86-unit mint shape, genesis-UTxO pin, or output-datum guards); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (97:11), no artifact. R27 battery CU-213.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): FAITHFUL. `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (artifacts shipped, params sidecar r37-batteries/CU-213.params.json); value battery r37-batteries/CU-213.json CLAIM-VERIFIED FAITHFUL (40 rows: 3 accepts, 37 rejects; rows acc-genesis-valid, acc-genesis-valid-idx-1, acc-genesis-extra-outputs, rej-genesis-not-at-index, rej-genesis-missing, rej-genesis-index-out-of-range, rej-genesis-negative-index, rej-redeemer-constr-1, rej-mint-leaf-qty-83, rej-mint-leaf-qty-85, rej-mint-missing-user, rej-mint-missing-ref, rej-mint-user-qty-2, rej-mint-extra-token, rej-mint-extra-policy, rej-no-nursery-output, rej-nursery-key-address, rej-nursery-other-script, rej-nursery-stake-credential, rej-nursery-datum-hash, rej-nursery-no-datum, rej-nursery-next-idx-1, rej-nursery-wrong-constructor, rej-no-root-output, rej-root-key-address, rej-root-stake-credential, rej-root-no-datum, rej-root-wrong-constructor, rej-root-cids-83, rej-root-cids-85, rej-root-one-cid-wrong, rej-root-rawcid-wrong, rej-root-version-2, rej-root-md-two-keys, rej-root-md-four-keys, rej-root-md-name-wrong, rej-root-md-image-wrong, rej-root-md-media-wrong, rej-root-md-key-missing, rej-rewarding-purpose) through the pinned pluc; runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the r27 refusal record and the r27 prefail probe are retired history (superseded_by pointers in r27-batteries/); the live claim rests on r37-batteries/CU-213.json above.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-213-cardano-masterpiece.abas:20:13: error: [ABAS-E2103]

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the w3f karda exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 40-row, 3 original accepts, 37 original rejects, 40 MATCH + 0 disclosed DIFF, default and -O1 agree under the pinned pluc (r36-batteries/CU-213-cardano-masterpiece.log). Example accept row acc-genesis-valid; example reject row rej-root-rawcid-wrong. PARTIAL: the spend states commit, edit and hatch are unrendered and not battery-witnessed.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: masterpiece_canvas/1 | clauses: 4

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("bmpHeader param relocated to PIC X(1078) VALUE SPACES placeholder (CBL...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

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

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-213-cardano-masterpiece.abas: purpose `minting+spending` -> `minting/spending`; CU-213-cardano-masterpiece.cabol: purpose `minting+spending` -> `minting/spending`; CU-213-cardano-masterpiece.clog: purpose `minting+spending` -> `minting/spending`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34, CBL-42 → CBL-44, KRD-30 → KRD-31.
