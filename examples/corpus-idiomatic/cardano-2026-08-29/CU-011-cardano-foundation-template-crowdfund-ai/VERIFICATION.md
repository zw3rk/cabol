# Verification — CU-011-cardano-foundation-template-crowdfund-ai

- date: 2026-09-26 (regenerated after W2 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-011, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 54-row wire battery PASS with the approved pluc (17 accept/accept, 37 reject/reject, 0 disclosed)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-011-cardano-foundation-template-crowdfund-ai --levels default,O1` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 54-row wire battery PASS (17 accept/accept, 37 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-011-CROWDFUND compiles clean at default and -O1 with the params sidecar applied

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1] --params <sidecar>` (battery CU-011, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 58-row wire battery PASS with the approved pluc (20 accept/accept, 38 reject/reject, 0 disclosed)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed with the frozen w3d3d karda executable
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 48-row, 18 original accepts, 30 original rejects, 48 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-011-cardano-foundation-template-crowdfund-ai.log). Rows: 48 tested. Example accept row acc-reclaim-partial; example reject row rej-reclaim-partial-conservation. Every row's expect was re-derived from crowdfund.ak (arm guards :46-50, :64-68, :69-94, :100-115; datum rule :33-40, :119-121; purpose fallback :125-127) and agrees with the sibling pascard FAITHFUL battery's original verdicts on all 48 rows.
- (retired form, superseded w3d3c2) the earlier PARTIAL battery over instance literals (beneficiary 0xbb*28, goal 5000000, deadline 100000) with fail-closed RECLAIM arms is replaced by this battery.

## pascard

- command: `_build/default/src/pascard/pascard_main.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateCrowdfund | uses: [PlutusV3]
- (superseded w3d2) lane w3a (Wave 3A PARTIAL, 2026-12-07): `pascard check` exit 0; `pascard compile --params r37-batteries/CU-011.params.json` exit 0 at default and -O1. Live battery r37-batteries/CU-011.json: CLAIM-VERIFIED PARTIAL, 13 rows through the pinned pluc at both levels (2 accepts matched, e.g. row acc-withdraw-goal-met; 6 rejects matched, e.g. row rej-withdraw-early; rows FAILCLOSED-donate-unrendered, FAILCLOSED-reclaim-unrendered, FAILCLOSED-datumless-unlock, FAILCLOSED-datumless-withdraw-unsigned and FAILCLOSED-withdraw-two-script-inputs are the disclosed fail-closed differences, the source accepts and the artifact rejects).
- (retired form, superseded w3a) lane l88 r27 (RECORDED GAP): r27 battery CU-011.json refused and r27 battery CU-011.prefail.json keeps the retired-form proof against r27-batteries/CU-011.prefail.pascard.
- lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1 (`--params corpus-idiomatic/cardano-2026-08-29/r37-batteries/CU-011.params.json`); (superseded w3d3) value battery r37-batteries/CU-011.json CLAIM-VERIFIED PARTIAL (45 rows: 16 accepts and 28 rejects match, 1 disclosed fail-closed DIFF: RECLAIM of a datum-hash UTxO with a witness datum, row disclosed-reclaim-hash-datum-utxo; accept example row acc-withdraw-goal-met, reject example row rej-withdraw-goal-missed; F1 DONATE and F2 datum-less closed; pinned pluc, default and -O1 agree).
- lane w3d3 (FAITHFUL, 2026-12-08): `pascard check` exit 0, compile exit 0 at default and -O1 (`--params corpus-idiomatic/cardano-2026-08-29/r37-batteries/CU-011.params.json`); value battery r37-batteries/CU-011.json CLAIM-VERIFIED FAITHFUL (48 rows: 18 accepts and 30 rejects match the source, no disclosed difference; the datum-hash rows acc-reclaim-hash-datum-utxo, acc-datumless-unlock-hash-unsupplied, rej-reclaim-hash-datum-drain-early and rej-reclaim-hash-datum-signer-not-in-ledger pin the ScriptInfo-datum rule; accept example row acc-withdraw-goal-met, reject example row rej-withdraw-goal-missed; pinned pluc, default and -O1 agree; log r37-batteries/CU-011.log).

## R1 C2 provenance

- 2026-10-07 (residual-closure R1 lane C2): re-leveled the SCRIPT-CONTEXT LINKAGE record from the mixed integer level family 01/02/03/04(+05/06) to the canonical identity family 01/05/10/15/20/25 — CBL-33 one-consistent-family law (the mixed spelling refused with PARSE-041: a 05/06 child desugars back onto the 02/03 levels and would re-nest the tree); tree shape, names, usages, tags, PICs all unchanged; depth-5/6 entries re-indented (cols 17/19) so every level number lexes before column 20; route after: `dune exec cabol -- parse <artifact>` exit 0.

## R4-P2 CU-011-cardano-foundation-template-crowdfund-ai provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the beneficiary/deadline deployment-relations bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-OWN-HASH is the CBL-30(3)/CU-084/CU-040 disclosed placeholder (VALU...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
