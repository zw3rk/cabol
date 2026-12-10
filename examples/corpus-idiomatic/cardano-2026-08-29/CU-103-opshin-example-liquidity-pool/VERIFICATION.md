# Verification — CU-103-opshin-example-liquidity-pool

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.cabol | Contract: CU-103-LIQUIDITY-POOL | Author: W4-CU-0103-CABOL
- Wave 3f (lane w3f-cu-103-cabol, 2026-12-09): artifact byte-identical; `_build/default/src/cabol.exe compile <artifact>` exit 0 at default and `-O 1`, and per-row `pluc --timeout 60 <uplc> --arg <rendered ctx>` over the 7 proposed rows gives 14/14 observed == expect_cabol (harness /tmp/w3f-C1/verify_CU103.py mirrors scripts/run_cabol_corpus_batteries.py)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (re-gated post w4-r1-revise 2026-09-28)
- diagnostic: name: OpshinExampleLiquidityPool | uses: [PlutusV3] | types: 12 | routines: 4 | statements: 1
- (retired form, superseded w3f) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3f) verdict battery pairs-3.json CU-103: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts).

- (retired form, superseded w3f) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-103.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted swap and upgrade pool operations; pricing/tally legs inexpressible); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (174:15), no artifact. R27 battery CU-103.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3f (2026-12-09): `pascard check` exit 0; compile exit 0 at default and -O1; value battery r37-batteries/CU-103.json CLAIM-VERIFIED FAITHFUL (67 rows: 18 accepts, 49 rejects) against the pinned source verdicts at default and -O1 through the pinned pluc (rows acc-add-valid, acc-add-floors, acc-remove-ceil-nonexact, acc-swap-a, acc-swap-b, acc-upgrade-valid, rej-add-deposit-b-short, rej-add-license-expired-closed-upper, rej-remove-ceil-nonexact-short, rej-swap-lp-minted, rej-upgrade-value-decreases, rej-purpose-minting among them). The r27 refusal record and prefail probe are retired history (superseded_by pointers in r27-batteries/).

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-103-opshin-example-liquidity-pool.abas:18:1: error: [ABAS-E2109]

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen w3f karda exe (da5efcf70)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3f battery: 106-row, 20 original accepts, 86 original rejects, 106 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-103-opshin-example-liquidity-pool.log). Rows: 106 tested. Example accept row acc-add-liquidity-honest; example reject row rej-add-counter-deposit-b-short-by-one.

## cardalog

- command: `cardalog check <artifact>` and `cardalog compile <artifact> [-O 1]` (test/cardalog/corpus_batteries/CU-103-opshin-example-liquidity-pool_battery.py)
- exit: 0
- mechanical state: checked-clean, compiled default + -O1, 106-row battery PASS (20 accept / 86 reject / 0 disclosed; dflt/-O1 agree)
- diagnostic: ok (Spending, 13 predicate(s))

## R1 C2 provenance

- 2026-10-07 (residual-closure R1 lane C2): re-leveled the SCRIPT-CONTEXT LINKAGE record from the mixed integer level family 01/02/03/04(+05/06) to the canonical identity family 01/05/10/15/20/25 — CBL-33 one-consistent-family law (the mixed spelling refused with PARSE-041: a 05/06 child desugars back onto the 02/03 levels and would re-nest the tree); tree shape, names, usages, tags, PICs all unchanged; depth-5/6 entries re-indented (cols 17/19) so every level number lexes before column 20; route after: `dune exec cabol -- parse <artifact>` exit 0.

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4PI provenance

- 2026-10-13 (lane R4PI, branch family/r4pi-res01, residual-closure R4 positional-io census class): cabol LIMITATIONS bullet sharpened in place (1): 'License gate (333-345)' — the stale 'value-of-input-asset N is integer-literal-only' index claim updated to name the landed runtime-index carrier (CALL "value-of-nth-input-asset", CBL-31/32); the leg remains fail-closed as a whole (inner-map enumeration + byte slice/big-endian decode; map-ops/bytestring classes own the remainder). Artifact bytes untouched (accepted row, goal §0.7).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.
