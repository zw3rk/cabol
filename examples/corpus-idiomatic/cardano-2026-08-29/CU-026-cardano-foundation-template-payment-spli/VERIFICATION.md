# Verification — CU-026-cardano-foundation-template-payment-spli

- date: 2026-09-23 (W1 authoring gate)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-026, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 33-row wire battery PASS with the approved pluc (12 accept/accept, 21 reject/reject, 0 disclosed)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-026-cardano-foundation-template-payment-spli --levels default,O1` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 33-row wire battery PASS (12 accept/accept, 21 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-026-PAYMENT-SPLITTER compiles clean at default and -O1 with the params sidecar applied

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: split_payment/1 | clauses: 0

## karda

- Wave 3d-3 (open-world re-expression): the unit is `PlutusV3.spending[`data; splitLogic]` over the three instance payees; the v0.1.0 `EqualSplitPayoutHolds` refusal no longer exists, and this artifact replaces it.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-3 battery: 30-row, 14 original accepts, 16 original rejects, 30 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-026-cardano-foundation-template-payment-spli.log). Rows cover the fee-payer partition, the equal split, the remainder window, the contract-input ADA-only rule (including the fee-payer token-carrying accept), datum-less spends and purpose paths.

## pascard

- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0; `pascard compile` exit 0 at default and `-O 1` (with the three-payee params sidecar r37-batteries/CU-026.params.json). Value battery r37-batteries/CU-026.json on original-shaped ScriptContext data (pinned pluc, default and -O1 agree): 35/35 rows match (15 accepts, e.g. rows acc-base-split-a-funds-10m-each, acc-payer-is-middle-payee-b, acc-zero-split-remainder-2; 20 rejects, e.g. rows rej-second-payee-input, rej-payee-c-unpaid, rej-remainder-3-equals-payee-count, rej-base-split-under-minting-purpose). RESULT: CLAIM-VERIFIED FAITHFUL (r37-batteries/CU-026.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- (retired form, superseded w3d3) diagnostic: name: CardanoFoundationTemplatePaymentSplitterScalus | params: [Context] | body: [accept]
- (retired form, superseded w3d3) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d3) verdict battery pairs-2.json CU-026-cardano-foundation-template-payment-spli: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).

- (retired form, superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-026.prefail value-proves the r22 fail-open (1 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (74:1), no artifact. R27 battery CU-026.json: CLAIM-VERIFIED RECORDED-GAP.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-026-cardano-foundation-template-payment-spli.abas: lane `w1-cu-0026-adabasic` -> `w1-cu-026-adabasic`; CU-026-cardano-foundation-template-payment-spli.cabol: lane `w1-cu-0026-cabol` -> `w1-cu-026-cabol`; CU-026-cardano-foundation-template-payment-spli.clog: lane `w1-cu-0026-cardalog` -> `w1-cu-026-cardalog`; CU-026-cardano-foundation-template-payment-spli.karda: lane `w1-cu-0026-karda` -> `w1-cu-026-karda`; CU-026-cardano-foundation-template-payment-spli.pascard: lane `w1-cu-0026-pascard` -> `w1-cu-026-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
