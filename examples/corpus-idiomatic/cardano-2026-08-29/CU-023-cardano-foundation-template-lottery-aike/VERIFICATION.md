# Verification — CU-023-cardano-foundation-template-lottery-aike

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-023, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 69-row original-shaped wire battery PASS with the approved pluc (15 accept/accept, 54 reject/reject, 0 disclosed; Wave 3d-2 numeral scan up to 64 bytes); every row is cited to lottery.ak lines and carries the original's verdict.

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-023-cardano-foundation-template-lottery-aike --levels default,O1` (approved pluc, sidecar `--params`)
- exit: 0
- mechanical state: 69-row wire battery PASS (15 accept/accept, 54 reject/reject, 0 disclosed) at default and -O1
- diagnostic: contract CU-023-LOTTERY compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 1
- mechanical state: parse-rejected-route-prelock
- diagnostic: cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.clog:217:22-217:22: invalid character '+'

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen Wave 3d-3 compiler
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 56-row, 12 original accepts, 44 original rejects, 56 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-023-cardano-foundation-template-lottery-aike.log). Rows: 56 tested. Example accept row SRC/settle-odd-sum-player1-wins; example reject row SRC/settle-reject-non-numeral. Spending arm: spent input by out ref, inline datum decoded explicitly under the datum-unread form; settle numerals checked by the bounded 64-byte decimal scan (row DIFF/settle-nine-digit-numeral).

## pascard

- lane w3d3 (FAITHFUL, 2026-12-09): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (frozen compiler, `--params r37-batteries/CU-023.params.json`); `python3 -I scripts/test/pascard/run_battery.py corpus-idiomatic/cardano-2026-08-29/r37-batteries/CU-023.json` (pinned pluc) RESULT: CLAIM-VERIFIED FAITHFUL, log r37-batteries/CU-023.log: 66 rows, 15 accepts (e.g. rows reveal1-accept, timeout2-accept, settle-hundred-digit-numeral-odd) and 51 rejects (e.g. rows timeout1-reject-at-deadline, timeout2-reject-inside-grace, settle-reject-colon-after-digit) match the source verdict at default and -O1, zero disclosed-difference rows. The r27 batteries CU-023.json and CU-023.prefail.json are retired history (`superseded_by`).

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateLottery | params: [Context] | body: [case]
- (superseded w3d3) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d3) verdict battery pairs-3.json CU-023: BASE-vs-HEAD agree (pinned pluc, default and -O1, 22 contexts).

- (superseded w3d3) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-023.prefail value-proves the r22 fail-open (4 accept-of-reject rows at default and -O1); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (71:15), no artifact. R27 battery CU-023.json: CLAIM-VERIFIED RECORDED-GAP.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("policy_id parameter relocated to WS-POLICY-ID disclosed placeholder (V...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4 R4MV provenance

- 2026-10-13 (lane R4MV, residual-closure R4 census classes): cabol LIMITATIONS bullet sharpened — the mint-field-views class landed (count-mint-assets-under-policy, CBL-42) and the accepted row's recorded "only"-leg residual is now exactly expressible; artifact bytes untouched (accepted row, goal §0.7); route re-run `dune exec cabol -- parse` exit 0. LIMITATIONS.md + VERIFICATION.md are the only files changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
