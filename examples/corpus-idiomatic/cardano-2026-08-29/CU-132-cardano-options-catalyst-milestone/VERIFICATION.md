# Verification — CU-132-cardano-options-catalyst-milestone

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.cabol | Contract: CU-132-CARDANO-OPTIONS-CATALYST | Author: W4-CU-0132-CABOL
- Wave 3f (lane w3f-cu-132-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 6 proposed rows gives 12/12 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU132.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoOptionsCatalystMilestone | uses: [PlutusV3] | types: 13 | routines: 8 | statements: 1
- (retired form, superseded w3f) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3f) verdict battery pairs-3.json CU-132: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts).
- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-132.prefail value-proves the pre-r27 form fail-open (execute/cancelEarly arms accept on lower-bound/signature alone); burn/payment legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (190:15), no artifact. R27 battery CU-132.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): `pascard check` exit 0; compile exit 0 at default and -O1 (params sidecar r37-batteries/CU-132.params.json); value battery r37-batteries/CU-132.json CLAIM-VERIFIED FAITHFUL (103 rows: 33 accepts, 70 rejects) against the pinned source verdicts at default and -O1 through the pinned pluc (rows acc-execute-basic, acc-retrieve, acc-cancel-early, acc-mint-valid, rej-execute-burn-short, rej-execute-underpaid-by-one, rej-retrieve-before-end, rej-cancel-early-at-cutoff, rej-mint-nft-missing, rej-purpose-rewarding among them). The r27 refusal record and prefail probe are retired history (superseded_by pointers in r27-batteries/).

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --params <sidecar>` (battery CU-132, default and -O1) plus `python3 test/adabasic/corpus_batteries/CU-132-cardano-options-catalyst-milestone_battery.py`
- exit: 0
- mechanical state: compiled clean at default and -O1; 46-row wire battery PASS with the approved pluc (12 accept/accept, 34 reject/reject, 0 disclosed; Wave 3f re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact> --params <sidecar>` (default and `-O 1`), executed via the frozen w3f karda exe (da5efcf70)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 67-row, 21 original accepts, 46 original rejects, 67 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-132-cardano-options-catalyst-milestone.log). Rows: 67 tested. Example accept row acc-execute-honest; example reject row rej-execute-payment-short-by-one.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1] --params CU-132-cardano-options-catalyst-milestone.params.json` (test/cardalog/corpus_batteries/)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 59-row battery PASS (17 accept / 42 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (multi:Spending+Minting, 8 predicate(s))

## R1 A1 provenance

- 2026-10-07, residual-closure-2026-10-05 lane A1 (worktree cabol-a1-res01, branch family/a1-res01, baseline c28eeb4ee):
- CU-132-cardano-options-catalyst-milestone.abas — the datum field access `ContractDatum.End` (route-refused `160:56 [ABAS-E2101] expected an identifier`: bare `End` lexes as the case-insensitive END keyword, ABA-18, so the field position has no identifier — `src/adabasic/syntax_for_parser.ml:36`) renamed to `EndBy` in the one REQUIRE leg and in the header schema-note field list; spelling-only rename of the artifact-owned stand-in schema (source field `end`), no policy change.
- LIMITATIONS.md — adabasic section gains the spelling-rename line.
- re-gate: `dune exec adabasic -- parse <artifact>` exit 0 (2026-10-07); supersedes the adabasic block above for this stage.

## R1 C2 provenance

- 2026-10-07 (residual-closure R1 lane C2): re-leveled the SCRIPT-CONTEXT LINKAGE record from the mixed integer level family 01/02/03/04(+05/06) to the canonical identity family 01/05/10/15/20/25 — CBL-33 one-consistent-family law (the mixed spelling refused with PARSE-041: a 05/06 child desugars back onto the 02/03 levels and would re-nest the tree); tree shape, names, usages, tags, PICs all unchanged; depth-5/6 entries re-indented (cols 17/19) so every level number lexes before column 20; route after: `dune exec cabol -- parse <artifact>` exit 0.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Validator parameters (nft_policy_id, fee_config_nft, own script hash, ...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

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

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-132-cardano-options-catalyst-milestone.cabol: purpose `spending+minting` -> `spending/minting`); coverage.jsonl artifact_sha256 updated for the touched artifact; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
