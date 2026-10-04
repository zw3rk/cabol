# Family contract coverage census (C32)

This report is generated from the compact census and checker-owned semantic law.

## Boundary

Declared implementation levels are derived from recorded evidence, not asserted: 40 L0. Every level above L0 requires an independent review entry in `test/family/cell_review.json`; the census cannot raise one on its own.

## Inventory

- Frontend sources by language (canonical family ports and current public samples): PasCard 15, AdaBasic 14, Karda 15, CardaLog 15.
- Language showcases (native demos and historical sources): PasCard 45, AdaBasic 18, Karda 7, CardaLog 16.
- Frontend sources total: 59.
- CABOL references: 8; Aiken references: 15; total source rows: 153.
- Equality groups: 0; implementations: 40; cells: 32.

## Semantic kernel

77 semantic cases and 54 derived ABI cases (9 variants × 6 categories). Inputs are raw Plutus Data trees with ScriptContext Constr 0, 16-field TxInfo, Spending Constr 1, Minting Constr 0, and nested-map Value.

## Karda boundary

R5 retired the tabular dialect. The public Karda route — library and CLI — rejects TABLE, ROW, SCHEMA, THRESHOLD, CONSTRAINT, table-form ASSERT, and SUM(column) at the first significant tabular token with the located code KARD-E1008, and no table parser or compiler remains callable. `ASSERT <value> IN SIGNERS` is Karda vector syntax and stays valid for any credential. FC00 uses the enrolled unconditional always-accept route (`require_always_accept`); it must accept materially different valid Spending contexts and reject malformed and wrong-purpose inputs through the shared ABI boundary.

## Declared cells

- 29 implementations at L0: root mismatch.
- 11 implementations at L0: no accepted source review.

Machine facts recorded for 53 sources: 53 reach their policy through a route that rejects malformed and semantically invalid input with a located diagnostic, and each carries an artifact digest and 12 vector outcomes checked against the policy the census owns.

- FC05/AdaBasic/cancel: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/AdaBasic/claim: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/CardaLog/cancel: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/CardaLog/claim: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/Karda/cancel: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/Karda/claim: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/PasCard/cancel: compiled and measured, but is not selected as qualifying implementation evidence.
- FC05/PasCard/claim: compiled and measured, but is not selected as qualifying implementation evidence.
- FC06/AdaBasic/refund: compiled and measured, but is not selected as qualifying implementation evidence.
- FC06/CardaLog/claim: compiled and measured, but is not selected as qualifying implementation evidence.
- FC06/CardaLog/port: compiled and measured, but is not selected as qualifying implementation evidence.
- FC06/CardaLog/refund: compiled and measured, but is not selected as qualifying implementation evidence.
- FC06/Karda/refund: compiled and measured, but is not selected as qualifying implementation evidence.

## Gap-closure note (2026-10-03, W1 stage)

The gap-closure campaign superseded this file's I-3-style updates for its
own scope (goal §0): capability coverage now derives from the gap census
(`scripts/test/family/gap_census.py`, baseline
`gap-closure-2026-10-03/census-stage0.json`) versus the shipped stage
lanes. After W1: value/multi-asset reads and redeemer payload binding are
sanctioned+implemented in all five languages (register amendments in
`corpus-translation-2026-09-17/sections/*.md`); identity, output-datum,
fences, arithmetic follow in W2. The 770 corpus artifacts' parse states
are unchanged (770/770 HOLD at the boundary — the new forms are
additive-only; corpus re-expression is follow-on work).

## Gap-closure W2 note (2026-10-04)

After W2: identity (own-script credential equality, role-token reads),
output-datum/continuation reads, validity upper bounds with strict
fences and infinite-bound fail-closure, and mul/div/mod arithmetic are
sanctioned + implemented in the family languages (registers amended,
21 proposals applied). The corpus artifacts' parse states remain
unchanged (770/770 HOLD at the W2 boundary) — the new forms are
additive-only; corpus re-expression is follow-on work with Q-R.

## Gap-closure Q-R note (2026-10-04)

After Q-R: the locked FC01 surface is accepted on the shipped base
routes in all five languages (register rows CBL-33, KRD-22, CLG-21,
ABA-27, PAS-05-amended — applied 23cf25885). The 618-row
accepted-pending-route backlog is resolved: **516 rows flipped to
`accepted`** by the scripted coverage.jsonl update, 102 honest residuals
keep their recorded state with first-error classes
(`gap-closure-2026-10-03/sweep-qr-final-reverification.jsonl`, commit
2dd36f6f8). CardaLog remains `accepted-pending-route` for *lowering*
(CLOG-LOCKED-ROUTE on `compile`), and the compile-gated sub-forms
(cabol `IS OMITTED`, adabasic initialized DIM) are recorded as such in
their register rows.

## Gap-closure W3 note (2026-10-05)

After W3: the rewarding purpose boundary is sanctioned + implemented in
all five family languages (CBL-35, PAS-24, ABA-28, KRD-23, CLG-22) and
cabol carries fail-closed bitwise word policies (CBL-34) — registers
applied 23cf25885 + befdbb280. Per-merge sweeps held 154 rows per
language (0 REGRESS); the final 770-row boundary sweep at close HEAD is
the goal §0 no-regression gate. Karda's conditional minting combinator
is declined-with-record (no expressible policy leg on the locked surface
— KRD-17 posture ladder; controller ruling 2026-10-05, recorded in the
status ledger). Remaining honest residuals at close: 102 route residuals
(first-error classes recorded), cardalog lowering (CLOG-LOCKED-ROUTE),
compile-gated sub-forms as recorded in their register rows.
