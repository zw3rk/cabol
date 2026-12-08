# Verification — CU-204-vesting

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile <artifact>` (battery CU-204, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 19-row wire battery PASS with the approved pluc (5 accept/accept, 14 reject/reject, 0 disclosed; Wave 3d-2 re-expression)

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.cabol | Contract: CU-204-VESTING | Author: W1-CU-0204-CABOL

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.clog:114:10-114:10: invalid character `<`: expected the `<=` comparison operator

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 90, column 5-line 90, column 33: unknown function `RedeemerDispatchSelectsClaim`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: Vesting | params: [Context] | body: [case]
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-204: BASE-vs-HEAD agree (pinned pluc, default and -O1, 15 contexts).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3); retired form, superseded w3c): r27 battery CU-204.prefail value-proved the pre-r27 form fail-open (Cancel accepted creator-signed cancels at or past the deadline) and the unit was refused at that time. Wave 3c FAITHFUL (2026-12-08): the compositional surface renders the Cancel before-fence, so row rej-cancel-at-deadline and row rej-cancel-after-deadline of r37-batteries/CU-204.json now reject and row acc-cancel-before-deadline accepts (CLAIM-VERIFIED FAITHFUL at default and -O1).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-204-vesting.abas: lane `w1-cu-0204-adabasic` -> `w1-cu-204-adabasic`; CU-204-vesting.cabol: lane `w1-cu-0204-cabol` -> `w1-cu-204-cabol`; CU-204-vesting.clog: lane `w1-cu-0204-cardalog` -> `w1-cu-204-cardalog`; CU-204-vesting.karda: lane `w1-cu-0204-karda` -> `w1-cu-204-karda`; CU-204-vesting.pascard: lane `w1-cu-0204-pascard` -> `w1-cu-204-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).
