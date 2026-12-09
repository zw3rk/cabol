# Verification — CU-234-hebi-example-contracts

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-234-hebi-example-contracts` (approved pluc)
- exit: 0
- mechanical state: 26-row wire battery PASS (8 accept/accept, 18 reject/reject, 0 disclosed), 52 runner rows at default and -O1, failures 0
- diagnostic: contract CU-234-HEBI-MARKETPLACE compiles clean at default and -O1; CAP-08 probe and `buy-shaped` gap row retired

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-234.json CLAIM-VERIFIED FAITHFUL (20/20 rows: 7 accepts, 13 rejects; pinned pluc, default and -O1 agree; r37-batteries/CU-234.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: HebiExampleContracts | uses: [PlutusV3] | types: 3 | statements: 11
- (superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-4.json CU-234: BASE-vs-HEAD agree (pinned pluc, default and -O1, 16 contexts).
- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-234.prefail value-proves the pre-r27 form fail-open Buy/Unlist arms (no exactly-one-own-input guard); located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (106:15), no artifact. R27 battery CU-234.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-234, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 26-row dual-verdict battery PASS with the approved pluc (8 accept/accept, 18 reject/reject, 0 disclosed; Wave 3d-3 positional datum read and constructor-id redeemer dispatch)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `KARDA_BIN` (Wave 3d-3e)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- mechanical state: compiled
- Wave 3d-3e battery: 20-row, 7 original accepts, 13 original rejects, 20 MATCH, 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-234-hebi-example-contracts.log). Rows: 20 tested. Example accept row acc-buy-exact-price; example reject row rej-buy-underpay.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: marketplace/1 | clauses: 6

## R1 C2 provenance

- 2026-10-07 (residual-closure R1 lane C2): re-leveled the SCRIPT-CONTEXT LINKAGE record from the mixed integer level family 01/02/03/04(+05/06) to the canonical identity family 01/05/10/15/20/25 — CBL-33 one-consistent-family law (the mixed spelling refused with PARSE-041: a 05/06 child desugars back onto the 02/03 levels and would re-nest the tree); tree shape, names, usages, tags, PICs all unchanged; depth-5/6 entries re-indented (cols 17/19) so every level number lexes before column 20; route after: `dune exec cabol -- parse <artifact>` exit 0.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
