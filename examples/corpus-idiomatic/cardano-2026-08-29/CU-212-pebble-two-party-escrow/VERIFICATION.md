# Verification — CU-212-pebble-two-party-escrow

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact> --params <sidecar>` (battery CU-212, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 58-row wire battery PASS with the approved pluc (21 accept/accept, 37 reject/reject, 0 disclosed; recover rendered from the spent output datum); every row is cited to index.pebble lines and carries a source-derived original verdict.

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-212-pebble-two-party-escrow` (approved pluc, `--params` from the sidecar)
- exit: 0
- mechanical state: 41-row wire battery PASS at default and -O1 (82 results, 0 failures, 0 disclosed gaps)
- diagnostic: contract CU-212-PEBBLE-ESCROW compiles clean at default and -O1

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: escrow_spend/1 | clauses: 10

## karda

- command: `karda check <artifact>` (frozen exe karda_main.exe)
- exit: 0
- Wave 3d-3 battery: 51-row, 24 original accepts, 27 original rejects, 51 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-212-pebble-two-party-escrow.log); params sidecar r36-batteries/CU-212-pebble-two-party-escrow.params.json.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: PebbleTwoPartyEscrow | params: [Context] | body: [case]
- (superseded w3d3) lane w3d2: `pascard check` exit 0; `pascard compile --params r37-batteries/CU-212.params.json` exit 0 at default and -O1; value battery r37-batteries/CU-212.json CLAIM-VERIFIED PARTIAL (42 rows: 13 accepts and 26 rejects agree with the source; 3 disclosed source-accept/artifact-reject recover rows div-recover-*).
- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0; `pascard compile --params r37-batteries/CU-212.params.json` exit 0 at default and -O1; `python3 -I scripts/test/pascard/run_battery.py corpus-idiomatic/cardano-2026-08-29/r37-batteries/CU-212.json` (pinned pluc, frozen compiler) RESULT: CLAIM-VERIFIED FAITHFUL, log r37-batteries/CU-212.log: 49 rows, 22 accepts and 27 rejects match the source, zero disclosed-difference rows. The recover fallback now accepts (rows div-recover-datum-wrong-tag, div-recover-datum-tag-seven, div-recover-missing-datum, acc-recover-datum-hash-wrong-tag, acc-recover-datum-integer), and rows rej-refund-state-datum-by-hash-unsigned and rej-redeemer-endpoint-3 still reject.
- (superseded w3d2) lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-4.json CU-212: BASE-vs-HEAD agree (pinned pluc, default and -O1, 20 contexts).
- (superseded w3d2) lane l88 r32 (PARTIAL, ADDENDUM 16, review r31 B1): rewritten artifact — `pascard check` exit 0; `pascard compile` (default and -O1) exit 0 with sidecar r32-batteries/CU-212.params.json, artifacts to /tmp. Batteries r32-batteries/CU-212.json (11 rows) + spec2 recover rows (2 rows). The r27 refusal and fail-open history stays recorded below (superseded).
- (retired form, superseded r32) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-212.prefail value-proves the pre-r27 form fail-open accept arm (no exactly-one-input or payment-pin guards) plus one-tick fail-open refund arm; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (111:15), no artifact. R27 battery CU-212.json: CLAIM-VERIFIED RECORDED-GAP.

## R1 K3 provenance

- CU-212-pebble-two-party-escrow.karda: import swapped EscrowDatumV1 -> EscrowV1 and reference retargeted to EscrowV1.escrow (the module declaring exactly the documented relocation shape: tag 0, fields deadline/buyer/seller/price in order, mined from this unit's own clog record; EscrowDatumV1 declares the CU-017 sum); the stated settle guards read the declared buyer/seller fields; datum-module paragraph updated; karda check now exits 0 (was KARD-E2830 at line 138).

## R1 A1 provenance

- 2026-10-07, residual-closure-2026-10-05 lane A1 (worktree cabol-a1-res01, branch family/a1-res01, baseline c28eeb4ee):
- CU-212-pebble-two-party-escrow.abas — the `CASE Accept` arm label (route-refused `112:14 [ABAS-E2101] CASE expects an integer, boolean, or string literal`: bare `Accept` lexes as the ACCEPT keyword, ABA-18, so `parse_literal` sees no identifier label — `src/adabasic/syntax_expression_parser.ml:364-386`) renamed to `AcceptTrade` (the CU-017 compound-label house form; `Refund`/`Settle`/`Recover` are not keywords and stand); header schema-note endpoint mapping updated to match; SELECT CASE with identifier labels is in-grammar at HEAD, so the CASE dispatch keeps its exact per-arm semantics (a flat-REQUIRE conjunction would have been reject-all) — spelling-only rename, no policy change.
- LIMITATIONS.md — adabasic PascalCase-naming bullet updated in place (AcceptTrade).
- re-gate: `dune exec adabasic -- parse <artifact>` exit 0 (2026-10-07); supersedes the adabasic block above for this stage.

## R1 L2B provenance

- CU-212-pebble-two-party-escrow.clog: R1 L2B (residual-closure 2026-10-05) reordered each clause body so the signer key is bound from the context (tx_signer/2) BEFORE the escrow_buyer/escrow_seller deployment-filter goal (accept 242:19-242:25 was the located CLOG-E3009 In-not-bound refusal; refund and settle carried the same fresh-key shape behind the first error). Declared modes unchanged — ::in filters over a bound key exactly as the artifact header documents (the class card's bind-from-context fix; the CU-136 campaign_owner/1 pattern). Clauseless relations still carry no facts, so the unsatisfiable-until-deployment posture is unchanged. Route re-run: `dune exec cardalog -- check` exits 0 (cardalog.locked.manifest.v1 rendered). Sibling-language artifacts untouched.

## R4-P2 CU-212-pebble-two-party-escrow provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the buyer/seller/price bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("buyer/seller/price parameters relocate to WORKING-STORAGE placeholders...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.
- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("accept leg 3 needs this validator's own script credential hash; no sel...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape / dead-consumer / machinery); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## lane 90 r37 provenance

- 2026-11-25 (lane 90 r37, review r36 B4): artifact rewritten to instance constants (buyer 0xaa / seller 0xbb literals, CU-148 precedent) with a datum gate to the source wire shape Constr 0 [I deadline]; r36 EscrowV1 4-field relocation removed. Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; r37 22-row original-shaped battery via the pinned pluc: 9 original accepts, 13 original rejects, 6 disclosed DIFFs, 0 wrong-accepts at both levels. LIMITATIONS.md karda + karda-r37 battery sections and header banner rewritten. Claim: PARTIAL.

## lane 90 r36 provenance

- 2026-11-24 (lane 90 r36): artifact rewritten from the redeemer-blind settle-only spendingValidator form (prior RECORDED-GAP) to the anyValidator + Spending-cast + on[redeemer] dispatch form (settle/refund arms stated; accept/recover arms fail closed, recover over a documented index dispute; other arm rejects). Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; 12-row battery via pluc: 10 MATCH + 2 disclosed DIFFs at both levels, 0 wrong-accepts. LIMITATIONS.md karda section and battery section updated; header banner rewritten. Claim: PARTIAL.
