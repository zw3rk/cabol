# Verification — CU-130-spectrum-finance-cardano-dex

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-130-spectrum-finance-cardano-dex` (approved pluc, default and -O1)
- exit: 0
- mechanical state: 87-row wire battery PASS (35 accept/accept, 52 reject/reject, 0 gap) at default and -O1
- diagnostic: contract CU-130-SPECTRUM-POOL compiles clean at default and -O1 (needs CALL "value-entry-count", Wave 3e-1 unlock); failures: 0

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: SpectrumFinanceCardanoDex | params: [Context] | body: [case]
- lane w3d3: `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-130.json CLAIM-VERIFIED FAITHFUL (87/87 rows: 35 accepts, 52 rejects, 0 disclosed; pinned pluc, default and -O1; source-derived oracle over the Plutarch V2 original, not executed on this wire). The shipped artifact renders all five actions on the original wire shape (Deposit, Redeem, Swap, Destroy and ChangeStakingPool), for example acc-deposit-proportional, acc-swap-x-in, acc-destroy-lq-exactly-1000 and acc-stake-head-admin-mints-one.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-130, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 87-row dual-verdict battery PASS with the approved pluc (35 accept/accept, 52 reject/reject, 0 disclosed; Wave 3d-3 open-world re-expression)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen w3d3 karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 87-row, 35 original accepts, 52 original rejects, 87 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-130-spectrum-finance-cardano-dex.log). Rows: 87 tested. Example accept row deposit-proportional; example reject row swap-x-in-over.
- Off-wire datums both match the source verdicts. Constr 0 [Constr, Constr, Constr, Constr, I, List, B] matches Destroy, which never reads lqBound. bare B matches a non-record datum (both reject). Constr 0 [Constr, Constr, I, Constr, I, List, I] matches an integer poolY (both reject).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: pool_validator/1 | clauses: 5

## R1 CD provenance

- CU-130-spectrum-finance-cardano-dex.cabol:362 — MOVE literal 9223372036854775807 (2^63-1, the source's maxLqCap banner) rewritten to 4611686018427387903 (2^62-1): the compiler's integer-literal path carries 63-bit host ints, and the uncaught `int_of_string` crash on the 19-digit literal was the CU-130 defect; the fix (this lane) refuses literals beyond +/- (2^62-1) with a located CABOL-LEXICAL-ERROR, and the class card's interim sanctioned form is a literal within that range, so the artifact now pins the in-range ceiling with the deviation stated in the banner comment (near-ceiling pool decodes clip one bit earlier than the source). Re-route after rewrite: `dune exec cabol -- parse <artifact>` exits 0 ("Successfully parsed", contract CU-130-SPECTRUM-POOL) — the cabol parse state above (exit 1, prelock diagnostic) is the pre-fix historical record, not the current route.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
