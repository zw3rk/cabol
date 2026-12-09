# Verification — CU-025-cardano-foundation-template-payment-spli

- date: 2026-09-23 (W1 authoring gate)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-025, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 32-row original-shaped wire battery PASS with the approved pluc (14 accept/accept, 18 reject/reject, 0 disclosed); every row is cited to payment-splitter.ak lines and carries the original's source-derived verdict.

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-025-cardano-foundation-template-payment-spli --workdir <workdir>` (approved pluc; `--params` from CU-025-cardano-foundation-template-payment-spli.params.json)
- exit: 0
- mechanical state: 32-row wire battery PASS (14 accept/accept, 13 reject/reject, 5 purpose reject/reject, 0 gap) at default and -O1, 64 runs, 0 failures
- diagnostic: contract CU-025-PAYMENT-SPLITTER compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: split_payment/1 | clauses: 0

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-2 (open-world re-expression): `PlutusV3.spending[`data; splitPayment]` with the fee as the ledger fee field and no datum codec under the datum-unread form.
- Net acceptance relation: the decision is the source's own. 22-row original-shaped battery, 11 original accepts, 11 original rejects, 22 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.
- battery: 22-row original-shaped battery via the pinned pluc, 11 original accepts, 11 original rejects, 22 MATCH + 0 disclosed DIFFs, default and -O1 agree (r36-batteries/CU-025-cardano-foundation-template-payment-spli.log).

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0; `pascard compile` exit 0 at default and `-O 1` (with the five-payee params sidecar r37-batteries/CU-025.params.json). Value battery r37-batteries/CU-025.json on original-shaped ScriptContext data (pinned pluc, default and -O1 agree): 32/32 rows match (14 accepts, e.g. rows acc-test-vector-p1-funds-3m-each, acc-payer-is-p3, acc-datum-less-spend; 18 rejects, e.g. rows rej-test-vector-only-p1-p2-paid, rej-extra-output-to-outsider, rej-fee-field-off-balance, rej-base-split-under-minting-purpose). RESULT: CLAIM-VERIFIED FAITHFUL (r37-batteries/CU-025.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: CardanoFoundationTemplatePaymentSplitter | params: [Context] | body: [accept]
- (retired form, superseded w3d3) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-2.json CU-025-cardano-foundation-template-payment-spli: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-025.prefail value-proves the r22 fail-open (1 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (66:1), no artifact. R27 battery CU-025.json: CLAIM-VERIFIED RECORDED-GAP.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-025-cardano-foundation-template-payment-spli.abas: lane `w1-cu-0025-adabasic` -> `w1-cu-025-adabasic`; CU-025-cardano-foundation-template-payment-spli.cabol: lane `w1-cu-0025-cabol` -> `w1-cu-025-cabol`; CU-025-cardano-foundation-template-payment-spli.clog: lane `w1-cu-0025-cardalog` -> `w1-cu-025-cardalog`; CU-025-cardano-foundation-template-payment-spli.karda: lane `w1-cu-0025-karda` -> `w1-cu-025-karda`; CU-025-cardano-foundation-template-payment-spli.pascard: lane `w1-cu-0025-pascard` -> `w1-cu-025-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
