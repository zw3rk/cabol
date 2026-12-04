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

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateTokenTransfer | params: [Context] | body: [require; accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-035-cardano-foundation-template-token-transf: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).

- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-035.prefail value-proves the r22 form is vacuous at default and -O1 (rejects the source-accepted receiver claim and dust escape; the zero-key receiver admits no witness); the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E005] (60:47), no artifact. R27 battery CU-035.json: CLAIM-VERIFIED RECORDED-GAP.

## adabasic

- command: `dune exec adabasic -- parse <artifact>` (executed via _build/install/default/bin/adabasic)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: contract: FamilyTokenTransfer | target: PlutusV3 | validators: 1 | validator 1: TokenTransfer (purpose: SPENDING, body items: 3)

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
