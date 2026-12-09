# Verification — CU-028-cardano-foundation-template-price-bet-sc

- date: 2026-09-29
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-028-cardano-foundation-template-price-bet-sc` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 59-row wire battery PASS (14 accept/accept, 45 reject/reject, 0 disclosed) at default and -O1, `failures: 0`
- diagnostic: contract CU-028-PRICEBET compiles clean at default and -O1 with the params sidecar applied

## pascard

- lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1 (with the Config sidecar r37-batteries/CU-028.params.json); value battery r37-batteries/CU-028.json CLAIM-VERIFIED FAITHFUL (88/88 rows: 26 accepts, 62 rejects; pinned pluc, default and -O1). Supersedes the r27 refusal battery CU-028.json and the r27 CU-028.prefail gap proof (retired history).
- (retired form, superseded w3d2) command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- (retired form, superseded w3d2) exit: 0
- (retired form, superseded w3d2) mechanical state: parsed-clean
- (retired form, superseded w3d2) diagnostic: name: CardanoFoundationTemplatePriceBetSc | params: [Context] | body: [case]
- (retired form, superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (retired form, superseded w3d2) verdict battery pairs-3.json CU-028: BASE-vs-HEAD agree (pinned pluc, default and -O1, 17 contexts).

- (retired form, superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-028.prefail value-proves the r22 form wrong at default and -O1 (1 accept-of-reject row plus 1 reject-of-accept row on the disclosed fail-closed Join leg); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E005] (144:55), no artifact. R27 battery CU-028.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-028, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 59-row wire battery PASS with the approved pluc (14 accept/accept, 45 reject/reject, 0 disclosed)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen `karda` exe
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 64-row, 18 original accepts, 46 original rejects, 64 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-028-cardano-foundation-template-price-bet-sc.log).

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-028, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 62-row wire battery PASS with the approved pluc (14 accept/accept, 48 reject/reject, 0 disclosed)

## R1 A1 provenance

- 2026-10-07, residual-closure-2026-10-05 lane A1 (worktree cabol-a1-res01, branch family/a1-res01, baseline c28eeb4ee):
- CU-028-cardano-foundation-template-price-bet-sc.abas — the Win arm's ELSE-less IF-guard (`IF Ctx.ValidityStart > BetState.Deadline THEN REJECT "deadline passed" END IF`; route-refused `150:13 [ABAS-E2101] IF requires ELSE before END IF` — the parser's block IF requires ELSE, `src/adabasic/syntax_parser.ml:709-712`) flattened to the exact-negation flat guard `REQUIRE Ctx.ValidityStart <= BetState.Deadline` per the ABA-27 skeleton (class-card route: guards are flat REQUIRE lines; `<=` is in-grammar, `src/adabasic/syntax.ml` Less_equal; REQUIRE-position comparison on Ctx.ValidityStart has corpus precedent CU-204 `ValidityStart <`), same acceptance relation incl. the fail-closed non-finite-bound class, dropped REJECT message text carried no policy; the stale header sentence "<= has no instance on this surface" retired in the same edit.
- LIMITATIONS.md — adabasic lane-uncertainty (1) superseded in place: the ELSE-less IF-guard spelling it describes no longer exists in the artifact.
- re-gate: `dune exec adabasic -- parse <artifact>` exit 0 (2026-10-07); supersedes the adabasic block above for this stage.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): CBL-42 → CBL-44, KRD-30 → KRD-31.
