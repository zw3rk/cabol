# Verification — CU-139-plutus-apps-use-case-simple-escrow

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-139, default and -O1)
- exit: 0
- mechanical state: 42-row wire battery PASS with the approved pluc at default and -O1 (15 accept/accept, 27 reject/reject, 0 disclosed)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-139-plutus-apps-use-case-simple-escrow --workdir <dir>` (approved pluc, default and -O1)
- exit: 0 (`rows: 84 failures: 0`, 42 battery rows x 2 levels)
- mechanical state: 42-row wire battery PASS (15 accept/accept, 27 reject/reject, 0 disclosed, 0 gap) at default and -O1
- diagnostic: contract CU-139-SIMPLE-ESCROW compiles clean at default and -O1 (Wave 3e-1, CALL "value-geq")

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: escrow_spend/1 | clauses: 6

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen `karda_main.exe`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 continuation 2 battery: 34-row battery: 16 original accepts, 18 original rejects, 34 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-139-plutus-apps-use-case-simple-escrow.log). Rows: 34 tested. Example accept row acc-redeem-paid-before-deadline; example reject row rej-redeem-underpaid-ada.
- (retired form, superseded w3d3c2) The prior located refusal gap is retired.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCaseSimpleEscrow | params: [Context] | body: [case]
- lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-139.json CLAIM-VERIFIED FAITHFUL (34/34 rows: 16 accepts, 18 rejects, verdicts derived from the original SimpleEscrow.hs:109-126; both Redeem and Refund arms rendered).
- (superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-4.json CU-139: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts).
- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-139.prefail value-proves the pre-r27 form fail-open (late redeem accepts on payment alone); deadline leg inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (83:15), no artifact. R27 battery CU-139.json: CLAIM-VERIFIED RECORDED-GAP.
- (superseded w3d2) lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (MAIN worktree CLI, artifacts to /tmp). Battery r32-batteries/CU-139.json: 10 spec rows; probe run log shows 8 OK, 1 FAIL-CLOSED (Redeem arm) and 1 DISCLOSED-DIFF (malformed unread paying) at default and -O1.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
