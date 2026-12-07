# Verification — CU-035-cardano-foundation-template-token-transf

- date: 2026-09-27
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `dune exec cabol -- parse <artifact>` (executed via _build/install/default/bin/cabol)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: Successfully parsed: examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.cabol | Contract: CU-035-TOKEN-TRANSFER | Author: W3-CU-0035-CABOL

## pascard

- command: `_build/default/src/pascard/pascard_main.exe parse <artifact>`
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateTokenTransfer | uses: [PlutusV3]
- lane w3a (Wave 3A PARTIAL, 2026-12-07): `pascard check` exit 0; `pascard compile --params r37-batteries/CU-035.params.json` exit 0 at default and -O1. Live battery r37-batteries/CU-035.json: CLAIM-VERIFIED PARTIAL, 15 rows through the pinned pluc at both levels (4 accepts matched, 10 rejects matched; row FAILCLOSED-second-script-input-asset-unsigned is the one disclosed fail-closed difference, the source accepts and the artifact rejects).
- (retired form, superseded w3a) lane l88 r27 (RECORDED GAP): r27 battery CU-035.json refused and r27 battery CU-035.prefail.json keeps the retired-form proof against r27-batteries/CU-035.prefail.pascard.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-035, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 22-row wire battery PASS with the approved pluc (12 accept/accept, 10 reject/reject, 0 disclosed)

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 118, column 5-line 118, column 30: unknown function `TokenTransferOutputsClean`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: token_withdraw/1 | clauses: 1

## R4-P2 CU-035-cardano-foundation-template-token-transf provenance (lane R4P2L, 2026-10-13)

- LIMITATIONS.md cardalog section only: the token_receiver/1 bullet sharpened to name the landed
  CLG-28/SUB-PARAM-1 parameter channel — which of the unit's deployment
  parameters are sidecar-bindable configuration versus identity-valued
  (key hashes stay outside the sidecar per SUB-PARAM-1/FAM-2, clauseless
  deployment-fact convention retained). The accepted artifact is byte-frozen
  (goal §0.7): no artifact change, no state change; every other file and
  section untouched.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Parameters are deployment placeholders (VALUE SPACES, CBL-30(3)) rathe...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
