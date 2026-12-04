# Verification — CU-127-muesliswap-order-book-contracts

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.cabol | Contract: CU-127-MUESLISWAP-ORDERBOOK | Author: W7-CU-0127-CABOL

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: MuesliswapOrderBookContracts | params: [ctx] | body: [require-cardano; case]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane l88 r2 port: `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-3.json CU-127: BASE-vs-HEAD agree (pinned pluc, default and -O1, 14 contexts).
- lane l88 r27 (PARTIAL, ADDENDUM 13(3)): r27 battery CU-127.json verifies 7/7 rows at default and -O1 (2 accepts + 5 rejects). Disclosure: PARTIAL subset: CancelOrder arm + dispatch only; FullMatch arm fail-closed (no matches accepted); datum ABI narrowed to the consumed creator field (buy currency/token/amount dropped); see unit header + LIMITATIONS.md pascard section. SUPERSEDED by the r31 conversion below (the flat ABI rejected every source-shaped datum).
- lane l88 r31 (RECORDED GAP, ADDENDUM 16, review r30 B1): no artifact ships — the nested source datum (OrderDatum = Constr 0 [Order]) has no surface read form; the honest DatumHasNestedOrder guard trips the located [PASC-EP-E008] refusal (parse exit 0, check/compile exit 1 at default and -O1, no artifact). r31 refusal battery r31-batteries/CU-127.json verifies the refusal. See unit header + LIMITATIONS.md pascard section (lane l88 r31).

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyMuesliSwapOrderBook | target: PlutusV3 | validators: 1 | validator 1: Order (purpose: SPENDING, body items: 2)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r37, verified this session)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- mechanical state: parsed-clean
- diagnostic: stamp=[RESIDUAL-SC] ok (warnings: BE-UPLC-STRUCT-W informational only)
- lane 90 r37 (review r36 B4): RECORDED-GAP converted to PARTIAL via the ADDENDUM-16 positional-nest route. Gates run by this lane: `karda check` exit 0; `karda compile` exit 0 at default and -O1; r37 21-row original-shaped battery via the pinned pluc: 7 original accepts, 14 original rejects, 1 disclosed DIFF (FullMatch proper), 0 wrong-accepts at both levels. The r36 KARD-E2905 refusal stub is replaced by the shipping artifact (the refusal diagnostic stays recorded in the r36 battery section as history).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: order/1 | clauses: 4

## R1 C2 provenance

- 2026-10-07 (residual-closure R1 lane C2): re-leveled the SCRIPT-CONTEXT LINKAGE record from the mixed integer level family 01/02/03/04(+05/06) to the canonical identity family 01/05/10/15/20/25 — CBL-33 one-consistent-family law (the mixed spelling refused with PARSE-041: a 05/06 child desugars back onto the 02/03 levels and would re-nest the tree); tree shape, names, usages, tags, PICs all unchanged; depth-5/6 entries re-indented (cols 17/19) so every level number lexes before column 20; route after: `dune exec cabol -- parse <artifact>` exit 0.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-OWN-HASH is the CBL-30(3) disclosed deployment placeholder (VALUE S...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4PI provenance

- 2026-10-13 (lane R4PI, branch family/r4pi-res01, residual-closure R4 positional-io census class): cabol LIMITATIONS bullet sharpened in place (1): 'Leg 2 (OrderValidator.hs:145-146)' — the stale 'no runtime input index on this surface' claim updated to name the landed runtime-index carrier (CALL "value-of-nth-input-asset", CBL-31/32); the accepted artifact's fail-open sum restatement stands as history (byte-frozen, goal §0.7). Artifact bytes untouched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
