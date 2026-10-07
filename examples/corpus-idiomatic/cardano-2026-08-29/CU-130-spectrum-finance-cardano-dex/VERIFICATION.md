# Verification — CU-130-spectrum-finance-cardano-dex

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.cabol:304:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard, snapshot copy)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: SpectrumFinanceCardanoDex

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock (re-gated post w4-r1-revise 2026-09-28)
- diagnostic: examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.abas:104:1: [ABAS-E2101] TARGET requires a dotted target name

## karda

- command: `dune exec karda -- check <artifact>` (executed via _build/install/default/bin/karda, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: karda syntax line 1, column 1-line 1, column 1: unexpected character

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog, snapshot copy)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-130-spectrum-finance-cardano-dex/CU-130-spectrum-finance-cardano-dex.clog:175:47-175:47: invalid character '['

## R1 CD provenance

- CU-130-spectrum-finance-cardano-dex.cabol:362 — MOVE literal 9223372036854775807 (2^63-1, the source's maxLqCap banner) rewritten to 4611686018427387903 (2^62-1): the compiler's integer-literal path carries 63-bit host ints, and the uncaught `int_of_string` crash on the 19-digit literal was the CU-130 defect; the fix (this lane) refuses literals beyond +/- (2^62-1) with a located CABOL-LEXICAL-ERROR, and the class card's interim sanctioned form is a literal within that range, so the artifact now pins the in-range ceiling with the deviation stated in the banner comment (near-ceiling pool decodes clip one bit earlier than the source). Re-route after rewrite: `dune exec cabol -- parse <artifact>` exits 0 ("Successfully parsed", contract CU-130-SPECTRUM-POOL) — the cabol parse state above (exit 1, prelock diagnostic) is the pre-fix historical record, not the current route.

