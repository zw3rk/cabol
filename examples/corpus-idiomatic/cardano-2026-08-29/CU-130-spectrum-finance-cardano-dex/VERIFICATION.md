# Verification — CU-130-spectrum-finance-cardano-dex

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.cabol | Contract: CU-130-SPECTRUM-POOL | Author: W4-CU-0130-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: SpectrumFinanceCardanoDex | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-130: BASE-vs-HEAD agree (pinned pluc, default and -O1, 14 contexts).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-130.prefail value-proves the pre-r27 form fail-open (deposit/swap/destroy/stake-change arms bare-accept source-rejects); successor/invariant legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (119:15), no artifact. R27 battery CU-130.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilySpectrumPool | target: PlutusV3 | validators: 1 | validator 1: Pool (purpose: SPENDING, body items: 2)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 164, column 126-line 164, column 156: unknown function `PoolDestroyMeetsLiquidityBound`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: pool_validator/1 | clauses: 5

## R1 CD provenance

- CU-130-spectrum-finance-cardano-dex.cabol:362 — MOVE literal 9223372036854775807 (2^63-1, the source's maxLqCap banner) rewritten to 4611686018427387903 (2^62-1): the compiler's integer-literal path carries 63-bit host ints, and the uncaught `int_of_string` crash on the 19-digit literal was the CU-130 defect; the fix (this lane) refuses literals beyond +/- (2^62-1) with a located CABOL-LEXICAL-ERROR, and the class card's interim sanctioned form is a literal within that range, so the artifact now pins the in-range ceiling with the deviation stated in the banner comment (near-ceiling pool decodes clip one bit earlier than the source). Re-route after rewrite: `dune exec cabol -- parse <artifact>` exits 0 ("Successfully parsed", contract CU-130-SPECTRUM-POOL) — the cabol parse state above (exit 1, prelock diagnostic) is the pre-fix historical record, not the current route.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
