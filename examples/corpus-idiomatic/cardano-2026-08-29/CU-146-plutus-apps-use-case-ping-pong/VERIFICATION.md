# Verification — CU-146-plutus-apps-use-case-ping-pong

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-146-plutus-apps-use-case-ping-pong`
- exit: 0 (rows: 78 failures: 0 = 39 battery rows x default -O3 and -O1, approved pluc)
- mechanical state: compiled clean; 39 rows (18 ACCEPT / 21 REJECT wire rows), expect_cabol == expect_original on every row, 0 gap rows

## pascard

- lane w3d2 (FAITHFUL, 2026-12-08): `pascard parse` exit 0 (`name: PlutusAppsUseCasePingPong`); `pascard check` exit 0; `pascard compile` default and `pascard compile -O 1` exit 0 with artifacts. Value battery r37-batteries/CU-146.json on original-shaped ScriptContext data (pinned pluc, default and -O1 agree): 11/11 rows match (6 accepts: rows stop-from-pinged, stop-from-ponged, stop-from-stopped, ping-from-ponged-continued, pong-from-pinged-continued, pong-from-pinged-overfunded; 5 rejects: rows ping-from-pinged, minting-purpose-stop, ping-from-ponged-underfunded, ping-from-ponged-wrong-state, pong-from-pinged-no-continuation). RESULT: CLAIM-VERIFIED FAITHFUL (r37-batteries/CU-146.log).
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PlutusAppsUseCasePingPong | params: [Context] | body: [case]
- controller r1 gate fix (2026-09-28): fresh fix lane repaired the grammar defect flagged by this gate
  (CU-146: second enum removed — the grammar admits one action type; CU-150: invented bare
  `require Datum.x >= 0` requirements removed — their posture admitted every input, since removed; CU-153: reserved-word
  constructor `Add` renamed `AddLiquidity`, wire tag unchanged). Controller re-gated: exit 0 parsed-clean.
  Recorded here and in the coverage row; senior reviewers re-review the final bytes.
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-146: BASE-vs-HEAD agree (pinned pluc, default and -O1, 12 contexts).
- (retired form, superseded r32) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-146.prefail value-proves the pre-r27 form fail-open (bare accepts admit wrong-state turns and malformed-datum spends); state gates inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (118:15), no artifact. R27 battery CU-146.json: CLAIM-VERIFIED RECORDED-GAP.
- lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): `pascard check` exit 0; `pascard compile` exit 0 at default and -O1 (MAIN worktree CLI, artifacts to /tmp). Battery r32-batteries/CU-146.json: 9 spec rows; probe run log shows 7 OK, 2 FAIL-CLOSED (stop-from-ponged, pong-from-pinged) at default and -O1.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact>` (battery CU-146, default and -O1)
- exit: 0
- mechanical state: 39-row wire battery PASS with the approved pluc at default and -O1 (18 accept/accept, 21 reject/reject, 0 disclosed; Wave 3d-3 tag dispatch closes the 2 index-only nullary decode rows)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda`
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 11-row, 6 original accepts, 5 original rejects, 11 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-146-plutus-apps-use-case-ping-pong.log). Rows: 11 tested. Example accept row stop-from-pinged; example reject row ping-from-pinged.
- (retired form, superseded w3d3) The prior located refusal was KARD-E2905 on `PingPongTurnPreservesValue`; that guard is gone.

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: ping_pong_state_machine_spend/1 | clauses: 11

## R1 K3 provenance

- CU-146-plutus-apps-use-case-ping-pong.karda: combinator datum reference retargeted PingPongStateV1.PingPongState -> PingPongStateV1.pinged (the module's declared tag-0 record of the source's three-constructor nullary sum; no single-tag spelling exists for the sum); policy reads no datum field and admits nothing, so the decode narrowing never changes acceptance; combinator comment updated; karda check now exits 0 (was KARD-E2830 at line 144).

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-OWN-HASH uses the CBL-30(3) VALUE SPACES deployment placeholder; if...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
